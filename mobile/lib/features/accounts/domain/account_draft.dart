import 'package:meta/meta.dart';

import '../../../core/money/currency.dart';
import '../../../core/money/money.dart';
import '../../../core/text/ascii_digits.dart';
import 'account_kind.dart';

/// What can be wrong with the account form. The UI maps each to localized text.
enum AccountFieldError { nameRequired, nameTooLong, amountInvalid, last4Invalid }

/// A validated account, ready to save.
@immutable
class AccountInput {
  const AccountInput({
    required this.kind,
    required this.name,
    required this.opening,
    this.provider,
    this.last4,
  });

  final AccountKind kind;
  final String name;

  /// Opening balance in the account's currency (may be negative, e.g. a card in debt).
  final Money opening;
  final String? provider;
  final String? last4;
}

/// The raw form values. [validate] turns them into an [AccountInput] or field errors.
@immutable
class AccountDraft {
  const AccountDraft({
    required this.kind,
    required this.name,
    required this.openingText,
    required this.currency,
    this.provider = '',
    this.last4 = '',
  });

  static const int maxName = 60;

  final AccountKind kind;
  final String name;
  final String openingText;
  final Currency currency;
  final String provider;
  final String last4;

  /// Field errors by field name: `name`, `opening`, `last4`. Empty when valid.
  Map<String, AccountFieldError> errors() {
    final name = this.name.trim();
    return {
      if (name.isEmpty) 'name': AccountFieldError.nameRequired,
      if (name.length > maxName) 'name': AccountFieldError.nameTooLong,
      if (_opening() == null) 'opening': AccountFieldError.amountInvalid,
      if (kind.hasLast4 && last4.trim().isNotEmpty && !RegExp(r'^\d{4}$').hasMatch(_last4()))
        'last4': AccountFieldError.last4Invalid,
    };
  }

  /// The validated input, or null if [errors] is not empty.
  AccountInput? validate() {
    if (errors().isNotEmpty) return null;
    final provider = kind.provider ?? (kind.hasFreeProvider ? this.provider.trim() : '');
    final last4 = kind.hasLast4 ? _last4() : '';
    return AccountInput(
      kind: kind,
      name: name.trim(),
      opening: _opening()!,
      provider: provider.isEmpty ? null : provider,
      last4: last4.isEmpty ? null : last4,
    );
  }

  /// Empty means zero. Accepts Urdu digits and grouping (see [Money.tryParse]).
  Money? _opening() =>
      openingText.trim().isEmpty ? Money.zero(currency) : Money.tryParse(openingText, currency);

  /// The last 4 as ASCII digits (Urdu keyboards type ۰–۹), or the raw text if it isn't
  /// four digits, so validation fails.
  String _last4() {
    final raw = last4.replaceAll(' ', '');
    final digits = asciiDigits(raw);
    return digits.length == raw.length ? digits : raw;
  }
}
