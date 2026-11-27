import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'package:invenman/app/core/app_exception.dart';
import 'package:invenman/app/core/domain_constants.dart';
import 'package:invenman/app/core/email_address.dart';
import 'package:invenman/models/invoice.dart';
import 'package:invenman/models/item.dart';
import 'package:invenman/models/shop_profile.dart';
import 'package:invenman/services/database/app_database.dart';
import 'package:invenman/services/invoice/invoice_fonts.dart';
import 'package:invenman/services/invoice/email_app_composer.dart';
import 'package:invenman/services/invoice/invoice_service.dart';
import 'package:invenman/services/invoice/mail_transport.dart';
import 'package:invenman/services/invoice/shop_profile_service.dart';
import 'package:invenman/services/inventory/inventory_service.dart';
import 'package:invenman/services/repositories/invoice_repository.dart';
import 'package:invenman/services/sales/sales_service.dart';
import 'package:invenman/services/secure/secret_store.dart';

class FakeTransport implements MailTransport {
  final List<OutgoingMail> sent = [];
  MailSendException? failWith;

  @override
  Future<void> send(OutgoingMail mail) async {
    if (failWith != null) throw failWith!;
    sent.add(mail);
  }
}

ByteData _font(String name) {
  final bytes = File('assets/fonts/$name').readAsBytesSync();
  return ByteData.sublistView(Uint8List.fromList(bytes));
}

Future<Item> _item() async {
  final now = DateTime.now().toUtc();
  await InventoryService.insertItem(
    Item(
      name: 'Galaxy A15',
      description: '',
      category: 'phone',
      costPrice: 17000,
      sellingPrice: 20000,
      quantity: 10,
      supplier: '',
      createdAt: now,
      updatedAt: now,
    ),
  );
  return (await InventoryService.fetchItems()).single;
}

Future<SaleOutcomeLike> _sell(
  Item item, {
  String? email,
  double price = 19000,
}) async {
  final o = await SalesService.sellItem(
    item: item,
    quantitySold: 1,
    sellPricePerUnit: price,
    paymentType: PaymentTypes.direct,
    customerName: 'Rahim Uddin',
    customerEmail: email,
  );
  return SaleOutcomeLike(o.saleRecordId, o.invoiceId, o.invoiceNumber);
}

class SaleOutcomeLike {
  final int saleId;
  final int invoiceId;
  final String number;
  SaleOutcomeLike(this.saleId, this.invoiceId, this.number);
}

Future<void> _configureEmail({String password = 'app-pass'}) async {
  final profile = await ShopProfileService.fetch();
  await ShopProfileService.save(
    profile.copyWith(
      shopName: 'Nayeem Telecom',
      email: 'owner@shop.example',
      smtpHost: 'smtp.example.com',
      smtpPort: 465,
      smtpSecurity: SmtpSecurity.ssl,
      emailMode: EmailModes.smtp,
      smtpUsername: 'owner@shop.example',
    ),
    smtpPassword: password,
  );
}

void main() {
  late FakeTransport transport;

  setUpAll(() {
    InvoiceService.fontsForTesting = InvoiceFonts.fromBytes(
      regular: _font('NotoSans-Regular.ttf'),
      bold: _font('NotoSans-Bold.ttf'),
    );
  });

  setUp(() async {
    await AppDatabase.useInMemoryDatabaseForTesting();
    SecretStore.instance = MemorySecretStore();
    transport = FakeTransport();
    InvoiceService.transportFactory = (_, _) => transport;
  });
  tearDown(AppDatabase.close);

  test('every sale gets the next invoice number', () async {
    final item = await _item();
    final a = await _sell(item);
    final b = await _sell(item);
    expect(a.number, 'INV-00001');
    expect(b.number, 'INV-00002');
  });

  test('a failed sale does not use up an invoice number', () async {
    final item = await _item();
    await expectLater(
      SalesService.sellItem(
        item: item,
        quantitySold: 99,
        sellPricePerUnit: 100,
        paymentType: PaymentTypes.direct,
      ),
      throwsA(isA<AppException>()),
    );
    expect((await _sell(item)).number, 'INV-00001');
  });

  test('snapshot freezes seller, buyer, discount against MRP', () async {
    final item = await _item();
    await _configureEmail();
    final sale = await _sell(item, email: 'Buyer@Mail.example');
    final invoice = (await InvoiceRepository.fetchById(sale.invoiceId))!;
    final s = invoice.snapshot;

    expect(s.seller.name, 'Nayeem Telecom');
    expect(s.buyer.email, 'buyer@mail.example');
    expect(s.total, 19000);
    expect(s.discountTotal, 1000);

    // Editing the profile later does not change the issued invoice.
    final profile = await ShopProfileService.fetch();
    await ShopProfileService.save(profile.copyWith(shopName: 'Renamed'));
    final again = (await InvoiceRepository.fetchById(sale.invoiceId))!;
    expect(again.snapshot.seller.name, 'Nayeem Telecom');
  });

  test('older sales get an invoice on first open', () async {
    final item = await _item();
    final sale = await _sell(item);
    final invoice = await InvoiceService.invoiceForSale(sale.saleId);
    expect(invoice.invoiceNumber, sale.number);
  });

  test('voiding the sale keeps the invoice, marked void', () async {
    final item = await _item();
    final sale = await _sell(item);
    await SalesService.voidSale(saleRecordId: sale.saleId, restock: true);

    final invoice = (await InvoiceRepository.fetchById(sale.invoiceId))!;
    expect(invoice.isVoid, isTrue);
    expect(invoice.saleRecordId, isNull);
    expect((await _sell(item)).number, 'INV-00002');
  });

  test('emails buyer and shop copy, then marks them sent', () async {
    await _configureEmail();
    final item = await _item();
    final sale = await _sell(item, email: 'buyer@mail.example');

    final report = await InvoiceService.deliverPending();
    expect(report.sent, 2);
    expect(transport.sent.map((m) => m.to).toSet(), {
      'buyer@mail.example',
      'owner@shop.example',
    });
    expect(
      transport.sent.first.attachments.single.bytes.take(4),
      '%PDF'.codeUnits,
    );

    final deliveries = await InvoiceService.deliveries(sale.invoiceId);
    expect(deliveries.every((d) => d.isSent), isTrue);
    expect((await InvoiceService.deliverPending()).nothingToDo, isTrue);
  });

  test('no mail settings means nothing is queued', () async {
    final item = await _item();
    final sale = await _sell(item, email: 'buyer@mail.example');
    expect(await InvoiceService.deliveries(sale.invoiceId), isEmpty);
  });

  test('missing password reports not configured and keeps the queue', () async {
    await _configureEmail(password: '');
    final item = await _item();
    await _sell(item, email: 'buyer@mail.example');
    final report = await InvoiceService.deliverPending();
    expect(report.notConfigured, isTrue);
    expect(await InvoiceRepository.fetchSendable(), hasLength(2));
  });

  test(
    'auth failure stops after one attempt and records a safe message',
    () async {
      await _configureEmail();
      final item = await _item();
      final sale = await _sell(item, email: 'buyer@mail.example');
      transport.failWith = const MailSendException(
        'Rejected',
        isAuthProblem: true,
      );

      final report = await InvoiceService.deliverPending();
      expect(report.failed, 1);
      final rows = await InvoiceService.deliveries(sale.invoiceId);
      expect(rows.where((d) => d.isFailed), hasLength(1));
      expect(rows.where((d) => d.isPending), hasLength(1));
    },
  );

  test('invalid buyer email blocks the sale', () async {
    final item = await _item();
    expect(
      () => _sell(item, email: 'not-an-email'),
      throwsA(isA<AppException>()),
    );
  });

  test('next invoice number can only move forward', () async {
    await ShopProfileService.setNextInvoiceNumber(500);
    final item = await _item();
    expect((await _sell(item)).number, 'INV-00500');
    expect(
      () => ShopProfileService.setNextInvoiceNumber(10),
      throwsA(isA<AppException>()),
    );
  });

  test('email address check rejects header injection', () {
    expect(EmailAddress.isValid('a@b.co'), isTrue);
    expect(EmailAddress.isValid('a@b.co\r\nBcc: x@y.z'), isFalse);
    expect(EmailAddress.isValid('a b@c.d'), isFalse);
    expect(EmailAddress.isValid('a@localhost'), isFalse);
  });

  test('voided invoices cannot be emailed', () async {
    await _configureEmail();
    final item = await _item();
    final sale = await _sell(item);
    await SalesService.voidSale(saleRecordId: sale.saleId, restock: false);
    final invoice = (await InvoiceRepository.fetchById(sale.invoiceId))!;
    expect(
      () => InvoiceService.emailInvoice(
        invoice: invoice,
        recipient: 'buyer@mail.example',
      ),
      throwsA(isA<AppException>()),
    );
    expect(invoice.status, InvoiceStatuses.voided);
  });

  test('email app mode queues nothing and drafts a full message', () async {
    final profile = await ShopProfileService.fetch();
    await ShopProfileService.save(
      profile.copyWith(
        shopName: 'Nayeem Telecom',
        email: 'owner@shop.example',
        phone: '01711-000000',
        smtpHost: 'smtp.example.com',
        smtpUsername: 'owner@shop.example',
      ),
    );
    final item = await _item();
    final sale = await _sell(item, email: 'buyer@mail.example');

    expect(await InvoiceService.deliveries(sale.invoiceId), isEmpty);

    final invoice = (await InvoiceService.findForSale(sale.saleId))!;
    final draft = EmailAppComposer.draft(
      invoice: invoice,
      profile: await ShopProfileService.fetch(),
    );
    expect(draft.to, 'buyer@mail.example');
    expect(draft.cc, 'owner@shop.example');
    expect(draft.subject, 'Your invoice INV-00001 from Nayeem Telecom');
    expect(draft.body, contains('Hello Rahim Uddin,'));
    expect(draft.body, contains('01711-000000'));
  });

  test('findForSale never issues a number', () async {
    final item = await _item();
    final sale = await _sell(item);
    await InvoiceRepository.fetchById(sale.invoiceId);
    expect(await InvoiceService.findForSale(sale.saleId + 99), isNull);
    expect((await _sell(item)).number, 'INV-00002');
  });
}
