import '../../../core/money/currency.dart';
import '../../../core/money/money.dart';

/// Keys on the quick-add keypad.
sealed class KeypadKey {
  const KeypadKey();
}

class DigitKey extends KeypadKey {
  const DigitKey(this.digits);

  /// "0"–"9", or "00".
  final String digits;
}

class DecimalKey extends KeypadKey {
  const DecimalKey();
}

class BackspaceKey extends KeypadKey {
  const BackspaceKey();
}

/// What the keypad has typed so far, as plain ASCII ("1500", "12.5"). Pure, so it is unit
/// tested; it never goes through `double`, and it refuses keys that would exceed the currency's
/// decimals or [Money.maxMinor].
abstract final class AmountKeypad {
  static String press(String text, KeypadKey key, Currency currency) => switch (key) {
    BackspaceKey() => text.isEmpty ? text : text.substring(0, text.length - 1),
    DecimalKey() =>
      currency.minorDigits == 0 || text.contains('.') ? text : (text.isEmpty ? '0.' : '$text.'),
    DigitKey(:final digits) => _digits(text, digits, currency),
  };

  static String _digits(String text, String digits, Currency currency) {
    var next = text;
    for (final d in digits.split('')) {
      final dot = next.indexOf('.');
      if (dot >= 0 && next.length - dot - 1 >= currency.minorDigits) break; // paisa full
      // No leading zeros: "0" then "5" is "5"; "00" on empty is "0".
      next = next == '0' ? d : '$next$d';
      if (Money.tryParse(next, currency) == null) return text; // over the cap
    }
    return next;
  }

  /// The typed amount, or null while nothing (or only zero) has been typed.
  static Money? value(String text, Currency currency) {
    final m = text.isEmpty ? null : Money.tryParse(text, currency);
    return m == null || m.isZero ? null : m;
  }
}
