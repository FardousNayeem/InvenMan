/// Phone number cleanup for the dialer, SMS and WhatsApp links.
library;

class PhoneNumber {
  PhoneNumber._();

  static final RegExp _separators = RegExp(r'[\s\-().]');
  static final RegExp _dialable = RegExp(r'^\+?\d+$');

  /// Digits with an optional leading `+`, or null when the input has other
  /// characters or fewer than 6 digits.
  static String? normalizeForDial(String raw) {
    final cleaned = raw.trim().replaceAll(_separators, '');
    if (!_dialable.hasMatch(cleaned)) return null;
    final digitCount = cleaned.startsWith('+')
        ? cleaned.length - 1
        : cleaned.length;
    return digitCount < 6 ? null : cleaned;
  }

  /// Full international number with no `+` or leading zeros, as `wa.me`
  /// expects, or null when it cannot be a real number.
  static String? toWhatsAppDigits(
    String raw, {
    String defaultCountryCode = '880',
  }) {
    final dial = normalizeForDial(raw);
    if (dial == null) return null;

    String digits;
    if (dial.startsWith('+')) {
      digits = dial.substring(1);
    } else if (dial.startsWith('00')) {
      digits = dial.substring(2);
    } else if (dial.startsWith('0')) {
      digits = '$defaultCountryCode${dial.substring(1)}';
    } else if (defaultCountryCode == '880' &&
        dial.length == 10 &&
        dial.startsWith('1')) {
      digits = '880$dial';
    } else {
      digits = dial;
    }

    digits = digits.replaceFirst(RegExp(r'^0+'), '');
    // "+880 01711..." keeps the local trunk zero after the country code.
    if (digits.startsWith('8800') && digits.length == 14) {
      digits = '880${digits.substring(4)}';
    }
    if (digits.length < 8 || digits.length > 15) return null;
    return digits;
  }
}
