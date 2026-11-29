import 'package:meta/meta.dart';

import '../../../core/db/tables/ledger_enums.dart';
import '../../../core/money/currency.dart';
import '../../../core/money/money.dart';
import '../../accounts/domain/account_kind.dart';

/// Expense or income (transfers are slice 4, adjustments slice 10).
enum EntryType {
  expense(TxnType.expense, CategoryKind.expense),
  income(TxnType.income, CategoryKind.income);

  const EntryType(this.txnType, this.categoryKind);

  final TxnType txnType;
  final CategoryKind categoryKind;
}

/// What can be wrong with an entry. The UI maps each to localized text.
enum EntryFieldError {
  amountRequired,
  amountInvalid,
  amountNotPositive,
  accountRequired,
  noteTooLong,
}

/// The payment method an account usually means (TXN-04); the person can change it.
PayMethod defaultMethodFor(AccountKind kind) => switch (kind) {
  AccountKind.cash || AccountKind.gullak => PayMethod.cash,
  AccountKind.bank => PayMethod.bankTransfer,
  AccountKind.jazzcash => PayMethod.jazzcash,
  AccountKind.easypaisa => PayMethod.easypaisa,
  AccountKind.otherWallet => PayMethod.otherOnline,
  AccountKind.card => PayMethod.card,
};

/// A validated expense or income, ready to save.
@immutable
class EntryInput {
  const EntryInput({
    required this.type,
    required this.amount,
    required this.accountId,
    required this.method,
    required this.purpose,
    required this.occurredOn,
    this.categoryId,
    this.note,
  });

  final EntryType type;

  /// Positive, in the account's currency.
  final Money amount;
  final String accountId;
  final PayMethod method;
  final PurposeType purpose;

  /// The calendar day it happened (local), shown and grouped by this.
  final DateTime occurredOn;
  final String? categoryId;
  final String? note;
}

/// Raw form values for TXN-01/TXN-02. Only the amount and the account are required; category
/// may be left empty ("Uncategorized", fixed later), so saving is never blocked by it.
@immutable
class EntryDraft {
  const EntryDraft({
    required this.type,
    required this.amountText,
    required this.currency,
    required this.accountId,
    required this.method,
    required this.purpose,
    required this.occurredOn,
    this.categoryId,
    this.note = '',
  });

  static const int maxNote = 500;

  final EntryType type;
  final String amountText;

  /// The chosen account's currency.
  final Currency currency;
  final String? accountId;
  final PayMethod method;
  final PurposeType purpose;
  final DateTime occurredOn;
  final String? categoryId;
  final String note;

  Map<String, EntryFieldError> errors() {
    final amount = Money.tryParse(amountText, currency);
    return {
      if (amountText.trim().isEmpty)
        'amount': EntryFieldError.amountRequired
      else if (amount == null)
        'amount': EntryFieldError.amountInvalid
      else if (!amount.isPositive)
        'amount': EntryFieldError.amountNotPositive,
      if (accountId == null) 'account': EntryFieldError.accountRequired,
      if (note.trim().length > maxNote) 'note': EntryFieldError.noteTooLong,
    };
  }

  EntryInput? validate() {
    if (errors().isNotEmpty) return null;
    final note = this.note.trim();
    return EntryInput(
      type: type,
      amount: Money.tryParse(amountText, currency)!,
      accountId: accountId!,
      method: method,
      // Purpose (spent / saved / given) describes money going out; income stays `spend`.
      purpose: type == EntryType.income ? PurposeType.spend : purpose,
      occurredOn: DateTime(occurredOn.year, occurredOn.month, occurredOn.day),
      categoryId: categoryId,
      note: note.isEmpty ? null : note,
    );
  }
}

/// `YYYY-MM-DD` for a local calendar day (what `occurred_on` stores).
String isoDate(DateTime day) =>
    '${day.year.toString().padLeft(4, '0')}-${day.month.toString().padLeft(2, '0')}-'
    '${day.day.toString().padLeft(2, '0')}';
