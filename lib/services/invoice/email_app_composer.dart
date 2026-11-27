import 'dart:io';

import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_email_sender/flutter_email_sender.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'package:invenman/app/core/app_exception.dart';
import 'package:invenman/app/core/email_address.dart';
import 'package:invenman/models/invoice.dart';
import 'package:invenman/models/shop_profile.dart';
import 'package:invenman/services/files/file_export_service.dart';
import 'package:invenman/services/invoice/invoice_service.dart';
import 'package:invenman/services/repositories/history_repository.dart';

class EmailDraft {
  final String to;
  final String cc;
  final String subject;
  final String body;

  const EmailDraft({
    required this.to,
    required this.cc,
    required this.subject,
    required this.body,
  });
}

class ComposeResult {
  /// False when the mail app could only take a mailto link (no attachment);
  /// the PDF was then saved for the user to attach.
  final bool attached;

  const ComposeResult({required this.attached});
}

/// Opens the device's own mail app with the invoice ready to send. Nothing is
/// sent by the app itself and no credentials are needed.
class EmailAppComposer {
  const EmailAppComposer._();

  /// Prefilled message the user can edit before handing it to the mail app.
  static EmailDraft draft({
    required Invoice invoice,
    required ShopProfile profile,
  }) {
    final s = invoice.snapshot;
    final shop = s.seller.name;
    final greeting = s.buyer.name.isEmpty ? 'Hello,' : 'Hello ${s.buyer.name},';
    final contact = [
      s.seller.phone,
      s.seller.email,
    ].where((v) => v.isNotEmpty).join('\n');
    final shopEmail = EmailAddress.normalize(profile.email);

    return EmailDraft(
      to: s.buyer.email,
      cc: profile.emailShopCopy && EmailAddress.isValid(shopEmail)
          ? shopEmail!
          : '',
      subject: 'Your invoice ${invoice.invoiceNumber} from $shop',
      body:
          '$greeting\n\n'
          'Thank you for your purchase. Your invoice ${invoice.invoiceNumber} '
          'is attached.\n\n$shop\n$contact\n',
    );
  }

  static Future<ComposeResult> compose({
    required Invoice invoice,
    required EmailDraft draft,
  }) async {
    if (invoice.isVoid) {
      throw const AppException.validation(
        code: 'invoice_void_email',
        message: 'A voided invoice cannot be emailed.',
      );
    }

    final recipient = EmailAddress.normalize(draft.to);
    if (recipient != null && !EmailAddress.isValid(recipient)) {
      throw const AppException.validation(
        code: 'invoice_invalid_recipient',
        message: 'The To address is not a valid email address.',
      );
    }
    final ccAddress = EmailAddress.normalize(draft.cc);
    if (ccAddress != null && !EmailAddress.isValid(ccAddress)) {
      throw const AppException.validation(
        code: 'invoice_invalid_cc',
        message: 'The CC address is not a valid email address.',
      );
    }
    final cc = ccAddress == null || ccAddress == recipient
        ? const <String>[]
        : [ccAddress];
    final subject = EmailAddress.headerSafe(draft.subject);
    final body = draft.body;

    final bytes = await InvoiceService.pdfBytes(invoice);
    final fileName = InvoiceService.fileName(invoice);
    final capabilities = await FlutterEmailSender.getCapabilities();

    var attached = capabilities.supportsAttachments;
    final attachmentPaths = <String>[];
    if (attached) {
      // A private temp copy: the mail app reads it, and the next compose
      // replaces it, so invoices do not pile up in shared folders.
      final dir = Directory(
        p.join((await getTemporaryDirectory()).path, 'invoice_outbox'),
      );
      if (await dir.exists()) await dir.delete(recursive: true);
      await dir.create(recursive: true);
      final file = File(p.join(dir.path, fileName));
      await file.writeAsBytes(bytes, flush: true);
      attachmentPaths.add(file.path);
    } else {
      final saved = await FileExportService.saveBytes(
        dialogTitle: 'Save the invoice to attach it',
        fileName: fileName,
        allowedExtensions: const ['pdf'],
        bytes: bytes,
      );
      if (!saved) {
        throw const AppException.validation(
          code: 'invoice_compose_cancelled',
          message: 'Save the PDF first so it can be attached.',
        );
      }
      attached = false;
    }

    try {
      await FlutterEmailSender.send(
        Email(
          subject: subject,
          recipients: [?recipient],
          cc: cc,
          body: body,
          attachmentPaths: attachmentPaths,
        ),
      );
    } on PlatformException {
      throw const AppException.unknown(
        code: 'email_app_unavailable',
        message:
            'No email app could be opened. Install or set up a mail app, or use Download PDF.',
      );
    }

    final s = invoice.snapshot;
    await HistoryRepository.logHistory(
      itemName: s.lines.isEmpty
          ? invoice.invoiceNumber
          : s.lines.first.description,
      action: 'Invoice Emailed',
      details:
          'Invoice: ${invoice.invoiceNumber}, Opened in email app${recipient == null ? '' : ', To: $recipient'}',
      meta: {
        'eventType': 'invoice_composed',
        'invoiceId': invoice.id,
        'invoiceNumber': invoice.invoiceNumber,
        'recipient': recipient,
        'attached': attached,
      },
    );

    return ComposeResult(attached: attached);
  }
}
