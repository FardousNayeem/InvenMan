import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show visibleForTesting;

import 'package:invenman/app/core/app_exception.dart';
import 'package:invenman/app/core/email_address.dart';
import 'package:invenman/models/invoice.dart';
import 'package:invenman/models/shop_profile.dart';
import 'package:invenman/services/invoice/invoice_font_cache.dart';
import 'package:invenman/services/invoice/invoice_fonts.dart';
import 'package:invenman/services/invoice/invoice_pdf_renderer.dart';
import 'package:invenman/services/invoice/mail_transport.dart';
import 'package:invenman/services/repositories/invoice_repository.dart';
import 'package:invenman/services/repositories/shop_profile_repository.dart';
import 'package:invenman/services/secure/secret_store.dart';

class DeliveryReport {
  final int sent;
  final int failed;
  final bool notConfigured;
  final String? firstError;

  /// Another send was already running; nothing was attempted by this call.
  final bool busy;

  const DeliveryReport({
    this.sent = 0,
    this.failed = 0,
    this.notConfigured = false,
    this.firstError,
    this.busy = false,
  });

  bool get nothingToDo => sent == 0 && failed == 0 && !notConfigured && !busy;
}

class InvoiceService {
  const InvoiceService._();

  /// Swapped in tests; production builds the SMTP transport from the profile.
  static MailTransport Function(ShopProfile profile, String password)
  transportFactory = (profile, password) =>
      SmtpMailTransport(profile: profile, password: password);

  @visibleForTesting
  static set fontsForTesting(InvoiceFonts fonts) =>
      InvoiceFontCache.instance.seed(fonts);
  static bool _delivering = false;

  static Future<Invoice> invoiceForSale(int saleRecordId) async {
    return await InvoiceRepository.fetchBySaleId(saleRecordId) ??
        await InvoiceRepository.issueForSale(saleRecordId);
  }

  /// Read-only: never issues a number. Use to show an existing invoice.
  static Future<Invoice?> findForSale(int saleRecordId) {
    return InvoiceRepository.fetchBySaleId(saleRecordId);
  }

  static Future<List<InvoiceDelivery>> deliveries(int invoiceId) {
    return InvoiceRepository.fetchDeliveries(invoiceId);
  }

  static String fileName(Invoice invoice) =>
      '${invoice.invoiceNumber.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_')}.pdf';

  /// Renders the stored snapshot. [paperFormat] overrides the format the
  /// invoice was issued with (for example a receipt copy of an A4 invoice).
  static Future<Uint8List> pdfBytes(
    Invoice invoice, {
    String? paperFormat,
  }) async {
    final fonts = await InvoiceFontCache.instance.fonts();
    final snapshot = paperFormat == null
        ? invoice.snapshot
        : invoice.snapshot.copyWith(paperFormat: paperFormat);
    return InvoicePdfRenderer.render(
      snapshot,
      fonts: fonts,
      logoBytes: await _readLogo(snapshot.logoPath),
      isVoid: invoice.isVoid,
    );
  }

  static Future<Uint8List?> _readLogo(String? path) async {
    if (path == null || path.trim().isEmpty) return null;
    try {
      final file = File(path);
      if (!await file.exists()) return null;
      return await file.readAsBytes();
    } on FileSystemException {
      return null;
    }
  }

  /// Queues an extra email of an invoice, then tries to send it.
  static Future<DeliveryReport> emailInvoice({
    required Invoice invoice,
    required String recipient,
  }) async {
    if (invoice.isVoid) {
      throw const AppException.validation(
        code: 'invoice_void_email',
        message: 'A voided invoice cannot be emailed.',
      );
    }
    final profile = await ShopProfileRepository.fetch();
    final role =
        EmailAddress.normalize(recipient) ==
            EmailAddress.normalize(profile.email)
        ? DeliveryRoles.shop
        : DeliveryRoles.buyer;
    await InvoiceRepository.queueDelivery(
      invoiceId: invoice.id!,
      recipient: recipient,
      role: role,
    );
    return deliverPending(invoiceId: invoice.id);
  }

  /// Sends queued invoice emails. Safe to call often: a second call while one
  /// is running returns immediately, and failed rows stop after 5 attempts.
  static Future<DeliveryReport> deliverPending({int? invoiceId}) async {
    if (_delivering) return const DeliveryReport(busy: true);
    _delivering = true;
    try {
      final queue = await InvoiceRepository.fetchSendable(invoiceId: invoiceId);
      if (queue.isEmpty) return const DeliveryReport();

      final profile = await ShopProfileRepository.fetch();
      final password = await SecretStore.instance.read(
        SecretStore.smtpPasswordKey,
      );
      if (!profile.sendsAutomatically || password == null || password.isEmpty) {
        return const DeliveryReport(notConfigured: true);
      }

      final transport = transportFactory(profile, password);
      final pdfCache = <int, Uint8List>{};
      var sent = 0;
      var failed = 0;
      String? firstError;

      for (final delivery in queue) {
        final invoice = await InvoiceRepository.fetchById(delivery.invoiceId);
        if (invoice == null || invoice.isVoid) continue;

        try {
          final bytes = pdfCache[invoice.id!] ??= await pdfBytes(invoice);
          await transport.send(_composeMail(profile, invoice, delivery, bytes));
          await InvoiceRepository.markDelivery(delivery.id!, sent: true);
          sent++;
        } on MailSendException catch (e) {
          await InvoiceRepository.markDelivery(
            delivery.id!,
            sent: false,
            error: e.message,
          );
          failed++;
          firstError ??= e.message;
          // A bad password fails every row the same way; stop early instead of
          // burning the remaining attempts.
          if (e.isAuthProblem) break;
        } on Exception {
          const message = 'The invoice PDF could not be prepared.';
          await InvoiceRepository.markDelivery(
            delivery.id!,
            sent: false,
            error: message,
          );
          failed++;
          firstError ??= message;
        }
      }

      return DeliveryReport(sent: sent, failed: failed, firstError: firstError);
    } finally {
      _delivering = false;
    }
  }

  static OutgoingMail _composeMail(
    ShopProfile profile,
    Invoice invoice,
    InvoiceDelivery delivery,
    Uint8List pdf,
  ) {
    final s = invoice.snapshot;
    final shop = s.seller.name;
    final isShopCopy = delivery.role == DeliveryRoles.shop;
    final greetingName = s.buyer.name.isEmpty ? '' : ' ${s.buyer.name}';

    final text = isShopCopy
        ? 'Shop copy of invoice ${invoice.invoiceNumber}'
              '${s.buyer.name.isEmpty ? '' : ' for ${s.buyer.name}'}.\n'
        : 'Hello$greetingName,\n\n'
              'Thank you for your purchase. Your invoice ${invoice.invoiceNumber} '
              'from $shop is attached.\n\n'
              '${[s.seller.phone, s.seller.email].where((v) => v.isNotEmpty).join('\n')}\n';

    return OutgoingMail(
      fromName: shop,
      // Most SMTP providers only relay mail sent from the signed-in account.
      fromAddress: profile.smtpUsername,
      replyTo: profile.email.isEmpty ? null : profile.email,
      to: delivery.recipient,
      subject: isShopCopy
          ? 'Shop copy: invoice ${invoice.invoiceNumber}'
          : 'Your invoice ${invoice.invoiceNumber} from $shop',
      text: text,
      attachments: [
        MailAttachment(
          fileName: fileName(invoice),
          contentType: 'application/pdf',
          bytes: pdf,
        ),
      ],
    );
  }

  /// Sends a short test email to the shop address using the given settings.
  static Future<void> sendTestEmail({
    required ShopProfile profile,
    required String password,
  }) async {
    final to =
        EmailAddress.normalize(profile.email) ??
        EmailAddress.normalize(profile.smtpUsername);
    if (!EmailAddress.isValid(to)) {
      throw const AppException.validation(
        code: 'smtp_test_no_address',
        message: 'Add a shop email first, so the test has somewhere to go.',
      );
    }
    await transportFactory(profile, password).send(
      OutgoingMail(
        fromName: profile.hasShopName ? profile.shopName : 'InvenMan',
        fromAddress: profile.smtpUsername,
        to: to!,
        subject: 'InvenMan test email',
        text: 'Email is set up. Invoices will be sent from this account.\n',
      ),
    );
  }
}
