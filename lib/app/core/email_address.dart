/// Pragmatic address check: one @, a dotted domain, no spaces or control
/// characters. CR/LF are rejected explicitly so an address can never inject
/// extra mail headers.
class EmailAddress {
  const EmailAddress._();

  static final RegExp _pattern = RegExp(
    r"^[A-Za-z0-9.!#$%&'*+/=?^_`{|}~-]+@[A-Za-z0-9](?:[A-Za-z0-9-]{0,61}[A-Za-z0-9])?(?:\.[A-Za-z0-9](?:[A-Za-z0-9-]{0,61}[A-Za-z0-9])?)+$",
  );

  static bool isValid(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty || v.length > 254) return false;
    if (v.contains('\r') || v.contains('\n')) return false;
    return _pattern.hasMatch(v);
  }

  /// Trimmed and lower-cased, or null when blank.
  static String? normalize(String? value) {
    final v = value?.trim() ?? '';
    return v.isEmpty ? null : v.toLowerCase();
  }

  /// Display names go into a mail header, so line breaks are removed.
  static String headerSafe(String value) {
    return value.replaceAll(RegExp(r'[\r\n]+'), ' ').trim();
  }
}
