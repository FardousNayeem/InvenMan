import 'package:flutter_test/flutter_test.dart';
import 'package:invenman/app/core/phone_number.dart';

void main() {
  group('normalizeForDial', () {
    test('strips spaces, dashes, brackets and dots', () {
      expect(PhoneNumber.normalizeForDial('01711-482913'), '01711482913');
      expect(
        PhoneNumber.normalizeForDial(' (017) 11.48 29-13 '),
        '01711482913',
      );
    });

    test('keeps a leading plus', () {
      expect(
        PhoneNumber.normalizeForDial('+880 1711-482913'),
        '+8801711482913',
      );
    });

    test('rejects letters, a plus in the middle and short input', () {
      expect(PhoneNumber.normalizeForDial('call me'), isNull);
      expect(PhoneNumber.normalizeForDial('01711abc913'), isNull);
      expect(PhoneNumber.normalizeForDial('0171+1482913'), isNull);
      expect(PhoneNumber.normalizeForDial('12345'), isNull);
      expect(PhoneNumber.normalizeForDial('+12345'), isNull);
      expect(PhoneNumber.normalizeForDial(''), isNull);
      expect(PhoneNumber.normalizeForDial('   '), isNull);
      expect(PhoneNumber.normalizeForDial('+'), isNull);
    });

    test('accepts six digits', () {
      expect(PhoneNumber.normalizeForDial('123456'), '123456');
    });
  });

  group('toWhatsAppDigits', () {
    const bd = '8801711482913';

    test('Bangladesh local mobile', () {
      expect(PhoneNumber.toWhatsAppDigits('01711-482913'), bd);
      expect(PhoneNumber.toWhatsAppDigits('01711 482 913'), bd);
    });

    test('Bangladesh with country code in any form', () {
      expect(PhoneNumber.toWhatsAppDigits('+8801711482913'), bd);
      expect(PhoneNumber.toWhatsAppDigits('8801711482913'), bd);
      expect(PhoneNumber.toWhatsAppDigits('008801711482913'), bd);
      expect(PhoneNumber.toWhatsAppDigits('+880 1711-482913'), bd);
    });

    test('Bangladesh with the trunk zero kept after the country code', () {
      expect(PhoneNumber.toWhatsAppDigits('+880 01711482913'), bd);
    });

    test('ten digits starting with 1 get the Bangladesh code', () {
      expect(PhoneNumber.toWhatsAppDigits('1711482913'), bd);
    });

    test('other international numbers keep their country digits', () {
      expect(PhoneNumber.toWhatsAppDigits('+44 7700 900123'), '447700900123');
      expect(PhoneNumber.toWhatsAppDigits('0044 7700 900123'), '447700900123');
      expect(PhoneNumber.toWhatsAppDigits('+91 98765-43210'), '919876543210');
      expect(PhoneNumber.toWhatsAppDigits('+1 (415) 555-0132'), '14155550132');
    });

    test('a single leading zero uses the default country code', () {
      expect(
        PhoneNumber.toWhatsAppDigits('07700 900123', defaultCountryCode: '44'),
        '447700900123',
      );
      expect(
        PhoneNumber.toWhatsAppDigits('098765 43210', defaultCountryCode: '91'),
        '919876543210',
      );
    });

    test('ten digit rule applies only to the Bangladesh default', () {
      expect(
        PhoneNumber.toWhatsAppDigits('1711482913', defaultCountryCode: '91'),
        '1711482913',
      );
    });

    test('output has no plus, spaces, dashes or leading zeros', () {
      final digits = PhoneNumber.toWhatsAppDigits('+00 880-1711-482913')!;
      expect(digits, matches(RegExp(r'^[1-9]\d+$')));
      expect(digits, bd);
    });

    test('rejects junk and numbers that are too short or too long', () {
      expect(PhoneNumber.toWhatsAppDigits(''), isNull);
      expect(PhoneNumber.toWhatsAppDigits('not provided'), isNull);
      expect(PhoneNumber.toWhatsAppDigits('01711-48291x'), isNull);
      expect(PhoneNumber.toWhatsAppDigits('+88O1711482913'), isNull);
      expect(PhoneNumber.toWhatsAppDigits('1234567'), isNull);
      expect(PhoneNumber.toWhatsAppDigits('+1234567'), isNull);
      expect(PhoneNumber.toWhatsAppDigits('0000000000'), isNull);
      expect(PhoneNumber.toWhatsAppDigits('1234567890123456'), isNull);
      expect(PhoneNumber.toWhatsAppDigits('++8801711482913'), isNull);
    });
  });
}
