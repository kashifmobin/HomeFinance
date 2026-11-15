import 'package:meta/meta.dart';

import 'currency.dart';

/// An amount of money: an integer number of minor units (paisa for PKR) in one currency.
///
/// This is the only type for amounts in the app (CLAUDE.md: never `double`). Dart `int` is
/// 64-bit on Android and iOS; amounts are capped at [maxMinor] (same cap as the API), so sums
/// and percent calculations can't overflow. Formatting for display lives in `MoneyFormatter`.
@immutable
class Money implements Comparable<Money> {
  const Money._(this.minor, this.currency);

  /// An amount in minor units, e.g. `Money.minor(125050, Currency.pkr)` is Rs 1,250.50.
  /// Throws [RangeError] beyond ±[maxMinor].
  factory Money.minor(int minor, Currency currency) => Money._(_checked(minor), currency);

  const Money.zero(this.currency) : minor = 0;

  /// Upper bound in minor units: 10 trillion rupees. Matches the backend's MAX_MINOR_UNITS.
  static const int maxMinor = 1000000000000000;

  /// The amount in minor units (paisa). This is what is stored and sent to the API.
  final int minor;
  final Currency currency;

  /// Parses what a user typed, digit by digit (never through `double`).
  ///
  /// Accepts ASCII, Arabic-Indic (٠–٩) and Urdu/Persian (۰–۹) digits; `.` or `٫` as the
  /// decimal point; `,` or `٬` as grouping in the whole-number part (Western `1,250,000` or
  /// lakh-style `12,50,000`); spaces; one leading `-` or `+`.
  /// Returns null for anything else, or for more decimals than the currency allows.
  static Money? tryParse(String input, Currency currency) {
    final s = _normaliseDigits(input).replaceAll(RegExp(r'[\s  ]'), '');
    final match = RegExp(r'^([+-]?)(\d+(?:,\d+)*)?(?:\.(\d*))?$').firstMatch(s);
    if (match == null) return null;
    final sign = match.group(1) == '-' ? -1 : 1;
    final whole = (match.group(2) ?? '').replaceAll(',', '');
    final fraction = match.group(3) ?? '';
    if (whole.isEmpty && fraction.isEmpty) return null;
    if (fraction.length > currency.minorDigits) return null;
    if (whole.length > 16) return null; // cannot fit under maxMinor; avoids int overflow

    final wholeValue = whole.isEmpty ? 0 : int.parse(whole);
    final fractionValue = int.parse(fraction.padRight(currency.minorDigits, '0').ifEmpty('0'));
    final minor = wholeValue * currency.minorPerMajor + fractionValue;
    if (minor > maxMinor) return null;
    return Money._(sign * minor, currency);
  }

  bool get isZero => minor == 0;
  bool get isNegative => minor < 0;
  bool get isPositive => minor > 0;

  Money abs() => isNegative ? Money._(-minor, currency) : this;

  Money operator +(Money other) {
    _requireSameCurrency(other);
    return Money._(_checked(minor + other.minor), currency);
  }

  Money operator -(Money other) {
    _requireSameCurrency(other);
    return Money._(_checked(minor - other.minor), currency);
  }

  Money operator -() => Money._(-minor, currency);

  /// Multiplies by a whole number (e.g. quantity). Throws [RangeError] beyond the cap.
  Money times(int factor) {
    if (factor != 0 && minor.abs() > maxMinor ~/ factor.abs()) {
      throw RangeError('Amount exceeds the supported range');
    }
    return Money._(minor * factor, currency);
  }

  /// Splits into [parts] amounts that always add up exactly; leftover minor units go to the
  /// first parts. Rs 100.00 split 3 → 33.34, 33.33, 33.33.
  List<Money> split(int parts) {
    if (parts <= 0) throw ArgumentError.value(parts, 'parts', 'must be positive');
    return allocate(List<int>.filled(parts, 1));
  }

  /// Splits by whole-number ratios (e.g. [2, 1] → two thirds and one third). Parts always add up
  /// exactly; leftover minor units go to the first parts with a non-zero ratio.
  List<Money> allocate(List<int> ratios) {
    if (ratios.isEmpty || ratios.any((r) => r < 0)) {
      throw ArgumentError.value(ratios, 'ratios', 'must be non-empty and non-negative');
    }
    final total = ratios.fold<int>(0, (a, b) => a + b);
    if (total == 0) throw ArgumentError.value(ratios, 'ratios', 'must not all be zero');

    // BigInt for the products: minor (≤ 10^15) × ratio could exceed 64 bits for large ratios.
    final bigMinor = BigInt.from(minor);
    final bigTotal = BigInt.from(total);
    final shares = [
      for (final r in ratios) (bigMinor * BigInt.from(r) ~/ bigTotal).toInt(), // truncates to 0
    ];
    var remainder = minor - shares.fold<int>(0, (a, b) => a + b);
    final step = remainder.sign;
    for (var i = 0; remainder != 0; i = (i + 1) % shares.length) {
      if (ratios[i] == 0) continue;
      shares[i] += step;
      remainder -= step;
    }
    return [for (final s in shares) Money._(s, currency)];
  }

  /// Whole percent of [total], rounded down (integer math; used for budget thresholds:
  /// under 80%, 80–100%, over). Rs 79.99 of Rs 100.00 → 79. [total] must be positive.
  int percentOf(Money total) {
    _requireSameCurrency(total);
    if (!total.isPositive) throw ArgumentError.value(total, 'total', 'must be positive');
    return _floorDiv(minor * 100, total.minor);
  }

  @override
  int compareTo(Money other) {
    _requireSameCurrency(other);
    return minor.compareTo(other.minor);
  }

  bool operator <(Money other) => compareTo(other) < 0;
  bool operator <=(Money other) => compareTo(other) <= 0;
  bool operator >(Money other) => compareTo(other) > 0;
  bool operator >=(Money other) => compareTo(other) >= 0;

  @override
  bool operator ==(Object other) =>
      other is Money && other.minor == minor && other.currency == currency;

  @override
  int get hashCode => Object.hash(minor, currency);

  /// Debug only. Use MoneyFormatter for anything a user sees.
  @override
  String toString() => 'Money(${currency.code} $minor)';

  void _requireSameCurrency(Money other) {
    if (other.currency != currency) {
      throw ArgumentError('Cannot combine ${currency.code} with ${other.currency.code}');
    }
  }

  static int _checked(int minor) {
    if (minor > maxMinor || minor < -maxMinor) {
      throw RangeError('Amount exceeds the supported range');
    }
    return minor;
  }

  static int _floorDiv(int a, int b) {
    final q = a ~/ b;
    return (a % b != 0 && (a < 0) != (b < 0)) ? q - 1 : q;
  }

  static String _normaliseDigits(String input) {
    final out = StringBuffer();
    for (final rune in input.runes) {
      if (rune >= 0x0660 && rune <= 0x0669) {
        out.writeCharCode(0x30 + rune - 0x0660); // Arabic-Indic digits
      } else if (rune >= 0x06F0 && rune <= 0x06F9) {
        out.writeCharCode(0x30 + rune - 0x06F0); // Urdu / Persian digits
      } else if (rune == 0x066B) {
        out.write('.'); // Arabic decimal separator
      } else if (rune == 0x066C) {
        out.write(','); // Arabic thousands separator
      } else {
        out.writeCharCode(rune);
      }
    }
    return out.toString();
  }
}

extension on String {
  String ifEmpty(String fallback) => isEmpty ? fallback : this;
}
