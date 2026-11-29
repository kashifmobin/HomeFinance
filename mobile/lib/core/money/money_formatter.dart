import 'package:intl/intl.dart';

import 'currency.dart';
import 'money.dart';

/// Formats [Money] for display. UI edge only: never parse its output back into an amount.
///
/// Built from integer parts (whole units and minor units), so no floating point is involved.
/// In Urdu (RTL) the amount is wrapped in Unicode left-to-right isolates so "Rs 1,250" keeps
/// its order inside right-to-left text.
class MoneyFormatter {
  MoneyFormatter(this.locale) : _grouping = NumberFormat.decimalPattern(_intlLocale(locale));

  /// App locale code: `en` or `ur`.
  final String locale;
  final NumberFormat _grouping;

  static final _lri = String.fromCharCode(0x2066); // LEFT-TO-RIGHT ISOLATE
  static final _pdi = String.fromCharCode(0x2069); // POP DIRECTIONAL ISOLATE

  /// `Rs 1,250.50`, `-Rs 1,250.50`, `+Rs 500.00` (with [showPlus]), `Rs 1,250` (with
  /// [hideZeroFraction] when there are no paisa).
  String format(Money money, {bool showPlus = false, bool hideZeroFraction = false}) {
    final currency = money.currency;
    final abs = money.minor.abs();
    final whole = abs ~/ currency.minorPerMajor;
    final fraction = abs % currency.minorPerMajor;

    final buffer = StringBuffer(_grouping.format(whole));
    if (currency.minorDigits > 0 && !(hideZeroFraction && fraction == 0)) {
      buffer
        ..write(_grouping.symbols.DECIMAL_SEP)
        ..write(fraction.toString().padLeft(currency.minorDigits, '0'));
    }

    final sign = money.isNegative ? '-' : (showPlus && money.isPositive ? '+' : '');
    final text = '$sign${symbolFor(currency)} $buffer';
    return locale == 'ur' ? '$_lri$text$_pdi' : text;
  }

  /// Editable text for a form field: `1500`, `-1500.50`. No symbol, grouping or isolates, and
  /// it parses back with `Money.tryParse`.
  static String plain(Money m) {
    final per = m.currency.minorPerMajor;
    final abs = m.minor.abs();
    final whole = abs ~/ per;
    final frac = abs % per;
    final sign = m.isNegative ? '-' : '';
    if (frac == 0) return '$sign$whole';
    return '$sign$whole.${frac.toString().padLeft(m.currency.minorDigits, '0')}';
  }

  /// Short symbol shown before the amount.
  static String symbolFor(Currency currency) => switch (currency.code) {
    'PKR' => 'Rs',
    _ => currency.code,
  };

  static String _intlLocale(String locale) => locale == 'ur' ? 'ur_PK' : 'en_PK';
}
