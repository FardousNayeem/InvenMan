import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:invenman/models/invoice.dart';
import 'package:invenman/models/shop_profile.dart';
import 'package:invenman/services/invoice/invoice_fonts.dart';
import 'package:invenman/services/invoice/invoice_pdf_renderer.dart';

Future<ByteData> _font(String name) async {
  final bytes = await File('assets/fonts/$name').readAsBytes();
  return ByteData.sublistView(bytes);
}

InvoiceSnapshot _snapshot({
  InvoiceBuyer buyer = const InvoiceBuyer(),
  List<InvoiceLine>? lines,
  String paymentType = 'direct',
  InvoiceInstallmentTerms? installment,
  String paperFormat = PaperFormats.a4,
  String layout = LetterheadLayouts.left,
}) {
  return InvoiceSnapshot(
    invoiceNumber: 'INV-2026-0042',
    issuedAt: DateTime.utc(2026, 11, 9, 8, 30),
    seller: const InvoiceSeller(
      name: 'Rahman Electronics',
      tagline: 'Phones, TVs and home appliances',
      phone: '+880 1711 000000',
      email: 'shop@example.com',
      address: '12 Station Road, Bogura',
      website: 'example.com',
      taxId: '000123456-0101',
    ),
    buyer: buyer,
    lines:
        lines ??
        const [
          InvoiceLine(
            description: 'Walton refrigerator 252L',
            detail: 'SN: WR-88213',
            quantity: 1,
            unitPrice: 21500,
            listPrice: 23000,
          ),
          InvoiceLine(
            description: 'Wall bracket',
            quantity: 2,
            unitPrice: 450.5,
            listPrice: 450.5,
          ),
        ],
    paymentType: paymentType,
    installment: installment,
    warranties: const {'Service': 12, 'Compressor': 60},
    currencyLabel: 'Tk',
    terms: 'Goods once sold are exchangeable within 7 days with the receipt.',
    accentColor: 0xFF2B4A7C,
    letterheadLayout: layout,
    paperFormat: paperFormat,
  );
}

void _expectPdf(Uint8List bytes) {
  expect(bytes.length, greaterThan(1000));
  expect(ascii.decode(bytes.sublist(0, 4)), '%PDF');
}

void main() {
  late InvoiceFonts fonts;

  setUpAll(() async {
    fonts = InvoiceFonts.fromBytes(
      regular: await _font('NotoSans-Regular.ttf'),
      bold: await _font('NotoSans-Bold.ttf'),
    );
  });

  test('A4 direct sale renders a PDF', () async {
    final bytes = await InvoicePdfRenderer.render(_snapshot(), fonts: fonts);
    _expectPdf(bytes);
  });

  test('installment invoice with a full buyer block renders', () async {
    final bytes = await InvoicePdfRenderer.render(
      _snapshot(
        buyer: const InvoiceBuyer(
          name: 'Rahim Uddin',
          phone: '01711000000',
          address: 'Satmatha, Bogura',
        ),
        paymentType: 'installment',
        installment: InvoiceInstallmentTerms(
          downPayment: 5000,
          financedAmount: 17401,
          months: 6,
          monthlyAmount: 2900.17,
          firstDueDate: DateTime.utc(2026, 12, 9),
        ),
        layout: LetterheadLayouts.center,
      ),
      fonts: fonts,
    );
    _expectPdf(bytes);
  });

  test('receipt80 wraps a 120 character item name', () async {
    final longName = List.filled(12, 'Long item ').join().substring(0, 120);
    expect(longName.length, 120);
    final bytes = await InvoicePdfRenderer.render(
      _snapshot(
        paperFormat: PaperFormats.receipt80,
        lines: [
          InvoiceLine(
            description: longName,
            detail: 'IMEI: 356789012345678',
            quantity: 3,
            unitPrice: 1234.5,
            listPrice: 1300,
          ),
        ],
      ),
      fonts: fonts,
    );
    _expectPdf(bytes);
  });

  test('40 lines paginate', () async {
    final lines = [
      for (var i = 0; i < 40; i++)
        InvoiceLine(
          description: 'Item number ${i + 1}',
          detail: i.isEven ? 'Batch B-$i' : '',
          quantity: i % 3 + 1,
          unitPrice: 100.0 * (i + 1),
          listPrice: 110.0 * (i + 1),
        ),
    ];
    final bytes = await InvoicePdfRenderer.render(
      _snapshot(lines: lines),
      fonts: fonts,
    );
    _expectPdf(bytes);
    expect(
      RegExp(r'/Type\s*/Page\b').allMatches(latin1.decode(bytes)).length,
      greaterThan(1),
    );
  });

  test('void invoice renders', () async {
    final bytes = await InvoicePdfRenderer.render(
      _snapshot(),
      fonts: fonts,
      isVoid: true,
    );
    _expectPdf(bytes);
  });

  test('money formats thousands and drops zero cents', () {
    expect(InvoicePdfRenderer.money(21500, 'Tk'), 'Tk 21,500');
    expect(InvoicePdfRenderer.money(1234.5, 'Tk'), 'Tk 1,234.50');
    expect(InvoicePdfRenderer.money(0, 'Tk'), 'Tk 0');
  });
}
