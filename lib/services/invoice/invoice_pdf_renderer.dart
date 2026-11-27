import 'dart:typed_data';

import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'package:invenman/models/invoice.dart';
import 'package:invenman/models/shop_profile.dart';
import 'package:invenman/services/invoice/invoice_fonts.dart';

part 'invoice_pdf_a4.dart';
part 'invoice_pdf_receipt.dart';

/// Renders an [InvoiceSnapshot] to PDF bytes. Pure Dart (no Flutter UI), so
/// it can run in a background isolate.
class InvoicePdfRenderer {
  const InvoicePdfRenderer._();

  static final _whole = NumberFormat('#,##0', 'en_US');
  static final _cents = NumberFormat('#,##0.00', 'en_US');
  static final _date = DateFormat('d MMM yyyy', 'en_US');

  static const _ink = PdfColors.grey900;
  static const _muted = PdfColors.grey700;
  static const _hairline = PdfColors.grey300;
  static const _void = PdfColors.red700;

  /// 'Tk 21,500', 'Tk 1,234.50'. Decimals only when the cents are non-zero.
  static String money(double value, String currency) {
    final abs = value.abs();
    final hasCents = (abs * 100).round() % 100 != 0;
    final digits = hasCents ? _cents.format(abs) : _whole.format(abs);
    final sign = value < 0 && (abs * 100).round() != 0 ? '-' : '';
    return currency.isEmpty ? '$sign$digits' : '$sign$currency $digits';
  }

  static Future<Uint8List> render(
    InvoiceSnapshot snapshot, {
    required InvoiceFonts fonts,
    Uint8List? logoBytes,
    bool isVoid = false,
  }) async {
    final logo = _decodeLogo(logoBytes);
    final doc = pw.Document(
      title: 'Invoice ${snapshot.invoiceNumber}',
      author: snapshot.seller.name,
      creator: 'InvenMan',
    );
    final r = _Renderer(snapshot, fonts, logo, isVoid);
    if (snapshot.paperFormat == PaperFormats.receipt80) {
      doc.addPage(r.receiptPage());
    } else {
      doc.addPage(r.a4Page());
    }
    return doc.save();
  }

  static pw.ImageProvider? _decodeLogo(Uint8List? bytes) {
    if (bytes == null || bytes.isEmpty) return null;
    try {
      return pw.MemoryImage(bytes);
    } catch (_) {
      // A corrupt logo file must not block issuing the invoice.
      return null;
    }
  }
}

class _Renderer {
  final InvoiceSnapshot s;
  final InvoiceFonts fonts;
  final pw.ImageProvider? logo;
  final bool isVoid;
  final PdfColor accent;

  _Renderer(this.s, this.fonts, this.logo, this.isVoid)
    : accent = PdfColor.fromInt(s.accentColor);

  bool get _installment =>
      s.paymentType == 'installment' && s.installment != null;

  String _m(double v) => InvoicePdfRenderer.money(v, s.currencyLabel);

  pw.TextStyle _text(double size, {PdfColor color = InvoicePdfRenderer._ink}) =>
      pw.TextStyle(fontSize: size, color: color);

  pw.TextStyle _bold(double size, {PdfColor color = InvoicePdfRenderer._ink}) =>
      pw.TextStyle(
        fontSize: size,
        color: color,
        fontWeight: pw.FontWeight.bold,
      );

  pw.ThemeData _theme(double baseSize) {
    final t = pw.ThemeData.withFont(base: fonts.regular, bold: fonts.bold);
    return t.copyWith(
      defaultTextStyle: t.defaultTextStyle.copyWith(
        fontSize: baseSize,
        color: InvoicePdfRenderer._ink,
        lineSpacing: 1.5,
      ),
    );
  }

  String get _paymentLabel => _installment
      ? 'Installment, ${s.installment!.months} months'
      : 'Paid in full';

  String get _issued => InvoicePdfRenderer._date.format(s.issuedAt.toLocal());

  String? get _firstDue {
    final d = s.installment?.firstDueDate?.toUtc();
    if (d == null) return null;
    // A calendar date stored as UTC midnight; toLocal would shift it a day
    // west of UTC.
    return InvoicePdfRenderer._date.format(DateTime(d.year, d.month, d.day));
  }

  String get _footerText => s.footer.trim().isEmpty
      ? 'Thank you for your purchase.'
      : s.footer.trim();

  List<String> get _contactParts => [
    if (s.seller.phone.isNotEmpty) 'Phone: ${s.seller.phone}',
    if (s.seller.email.isNotEmpty) 'Email: ${s.seller.email}',
    if (s.seller.website.isNotEmpty) s.seller.website,
  ];

  List<MapEntry<String, String>> _paymentRows() {
    if (_installment) {
      final i = s.installment!;
      return [
        MapEntry('Paid today (down payment)', _m(i.downPayment)),
        MapEntry('Balance on installment', _m(i.financedAmount)),
        MapEntry('Monthly installment (approx.)', _m(i.monthlyAmount)),
        if (_firstDue != null) MapEntry('First due date', _firstDue!),
        MapEntry('Months', '${i.months}'),
      ];
    }
    return [MapEntry('Paid', _m(s.total))];
  }

  pw.Widget _logo(double maxHeight, double maxWidth) => pw.ConstrainedBox(
    constraints: pw.BoxConstraints(maxHeight: maxHeight, maxWidth: maxWidth),
    child: pw.Image(logo!, fit: pw.BoxFit.contain),
  );

  static String _months(int m) => m == 1 ? '1 month' : '$m months';
}
