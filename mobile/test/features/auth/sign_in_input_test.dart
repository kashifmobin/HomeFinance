import 'package:flutter_test/flutter_test.dart';
import 'package:home_ledger/features/auth/domain/sign_in_input.dart';

void main() {
  group('isValidEmail', () {
    test('accepts ordinary addresses, ignoring surrounding spaces', () {
      expect(SignInInput.isValidEmail('ayesha@example.com'), isTrue);
      expect(SignInInput.isValidEmail('  a.b+c@mail.example.pk '), isTrue);
    });

    test('rejects obvious typos', () {
      for (final bad in ['', 'ayesha', 'ayesha@', '@example.com', 'ayesha@example', 'a b@c.com']) {
        expect(SignInInput.isValidEmail(bad), isFalse, reason: bad);
      }
    });

    test('rejects addresses longer than the API allows (254)', () {
      expect(SignInInput.isValidEmail('${'a' * 250}@b.co'), isFalse);
    });
  });

  group('normalizeCode', () {
    test('keeps ASCII digits and drops everything else', () {
      expect(SignInInput.normalizeCode('12 34-56'), '123456');
    });

    test('turns Urdu and Arabic digits into 0-9', () {
      expect(SignInInput.normalizeCode('۱۲۳۴۵۶'), '123456');
      expect(SignInInput.normalizeCode('٧٨٩٠١٢'), '789012');
    });

    test('stops at 6 digits (pasting a longer string)', () {
      expect(SignInInput.normalizeCode('Your code is 4821930'), '482193');
    });
  });
}
