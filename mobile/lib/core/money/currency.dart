import 'package:meta/meta.dart';

/// An ISO 4217 currency and how many minor units (decimal places) it uses.
@immutable
class Currency {
  const Currency._(this.code, this.minorDigits);

  /// Pakistani rupee: 1 rupee = 100 paisa. The app's default currency.
  static const Currency pkr = Currency._('PKR', 2);
  static const Currency usd = Currency._('USD', 2);
  static const Currency eur = Currency._('EUR', 2);
  static const Currency gbp = Currency._('GBP', 2);
  static const Currency aed = Currency._('AED', 2);
  static const Currency sar = Currency._('SAR', 2);

  static const List<Currency> supported = [pkr, usd, eur, gbp, aed, sar];

  /// Looks up a supported currency by its code (e.g. from the API or the database).
  static Currency? tryFromCode(String code) {
    for (final c in supported) {
      if (c.code == code) return c;
    }
    return null;
  }

  final String code;
  final int minorDigits;

  /// 10^minorDigits: minor units per major unit (100 for PKR).
  int get minorPerMajor {
    var f = 1;
    for (var i = 0; i < minorDigits; i++) {
      f *= 10;
    }
    return f;
  }

  @override
  bool operator ==(Object other) => other is Currency && other.code == code;

  @override
  int get hashCode => code.hashCode;

  @override
  String toString() => code;
}
