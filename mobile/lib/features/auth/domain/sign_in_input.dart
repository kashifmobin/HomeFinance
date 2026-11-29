import '../../../core/text/ascii_digits.dart';

/// Input rules for the sign-in screens, kept out of the widgets so they can be unit tested.
abstract final class SignInInput {
  static const codeLength = 6;

  /// Loose on purpose: the server does the real check. Catches typos like a missing `@` or dot.
  static final _email = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

  static bool isValidEmail(String email) {
    final e = email.trim();
    return e.length <= 254 && _email.hasMatch(e);
  }

  /// Digits only (Urdu/Arabic-Indic digits become 0–9), at most [codeLength] of them.
  static String normalizeCode(String input) => asciiDigits(input, max: codeLength);
}
