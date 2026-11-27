import 'package:flutter/services.dart' show ByteData, rootBundle;
import 'package:pdf/widgets.dart' as pw;

/// Fonts embedded in invoice PDFs (Noto Sans regular and bold).
class InvoiceFonts {
  final pw.Font regular;
  final pw.Font bold;

  const InvoiceFonts({required this.regular, required this.bold});

  static const _dir = 'assets/fonts';

  static Future<InvoiceFonts> load() async {
    final bytes = await Future.wait([
      rootBundle.load('$_dir/NotoSans-Regular.ttf'),
      rootBundle.load('$_dir/NotoSans-Bold.ttf'),
    ]);
    return InvoiceFonts.fromBytes(regular: bytes[0], bold: bytes[1]);
  }

  factory InvoiceFonts.fromBytes({
    required ByteData regular,
    required ByteData bold,
  }) {
    return InvoiceFonts(regular: pw.Font.ttf(regular), bold: pw.Font.ttf(bold));
  }
}
