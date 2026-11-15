/// Input rules for the sign-in screens, kept out of the widgets so they can be unit tested.
abstract final class SignInInput {
  static const codeLength = 6;

  /// Loose on purpose: the server does the real check. Catches typos like a missing `@` or dot.
  static final _email = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

  static bool isValidEmail(String email) {
    final e = email.trim();
    return e.length <= 254 && _email.hasMatch(e);
  }

  /// Keeps digits only, turning Urdu/Arabic-Indic digits (۰–۹, ٠–٩) into 0–9, since Urdu
  /// keyboards type those by default. The result has at most [codeLength] digits.
  static String normalizeCode(String input) {
    final out = StringBuffer();
    for (final rune in input.runes) {
      final digit = switch (rune) {
        >= 0x30 && <= 0x39 => rune - 0x30, // 0-9
        >= 0x06F0 && <= 0x06F9 => rune - 0x06F0, // ۰-۹ (Urdu, Persian)
        >= 0x0660 && <= 0x0669 => rune - 0x0660, // ٠-٩ (Arabic)
        _ => null,
      };
      if (digit != null) out.write(digit);
      if (out.length == codeLength) break;
    }
    return out.toString();
  }
}
