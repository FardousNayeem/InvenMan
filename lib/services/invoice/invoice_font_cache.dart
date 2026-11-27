import 'package:invenman/services/invoice/invoice_fonts.dart';

/// Fonts are about 1.5 MB, so they are read from the bundle once per run and
/// shared by every invoice render.
class InvoiceFontCache {
  InvoiceFontCache._();

  static final InvoiceFontCache instance = InvoiceFontCache._();

  InvoiceFonts? _fonts;
  Future<InvoiceFonts>? _loading;

  Future<InvoiceFonts> fonts() async {
    final ready = _fonts;
    if (ready != null) return ready;
    return _loading ??= InvoiceFonts.load().then((f) {
      _fonts = f;
      _loading = null;
      return f;
    });
  }

  /// Tests load fonts from files instead of the asset bundle.
  void seed(InvoiceFonts fonts) => _fonts = fonts;
}
