import 'package:meta/meta.dart';

import '../../../core/db/tables/ledger_enums.dart';
import '../../../core/money/currency.dart';
import '../../../core/money/money.dart';
import '../../accounts/domain/account_kind.dart';
import 'tag_text.dart';

/// Expense, income or transfer (adjustments come with reconciliation, slice 10).
enum EntryType {
  expense(TxnType.expense, CategoryKind.expense),
  income(TxnType.income, CategoryKind.income),

  /// Moves money between two of your accounts. Not income or expense (TXN-03).
  transfer(TxnType.transfer, null);

  const EntryType(this.txnType, this.categoryKind);

  final TxnType txnType;

  /// Null for transfers, which have no category.
  final CategoryKind? categoryKind;
}

/// What can be wrong with an entry. The UI maps each to localized text.
enum EntryFieldError {
  amountRequired,
  amountInvalid,
  amountNotPositive,
  accountRequired,
  toAccountRequired,
  sameAccount,
  noteTooLong,
  counterpartyTooLong,
  tooManyTags,
  tagTooLong,
  methodLabelTooLong,
}

/// The payment method an account usually means (TXN-04); the person can change it.
PayMethod defaultMethodFor(AccountKind kind) => switch (kind) {
  AccountKind.cash || AccountKind.gullak => PayMethod.cash,
  AccountKind.bank => PayMethod.bankTransfer,
  AccountKind.jazzcash => PayMethod.jazzcash,
  AccountKind.easypaisa => PayMethod.easypaisa,
  AccountKind.nayapay => PayMethod.nayapay,
  AccountKind.sadapay => PayMethod.sadapay,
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
    this.toAccountId,
    this.categoryId,
    this.note,
    this.counterparty,
    this.tags = const [],
    this.methodLabel,
  });

  final EntryType type;

  /// Positive, in the account's currency.
  final Money amount;

  /// The account the money is in (expense, income) or leaves (transfer).
  final String accountId;

  /// Where a transfer goes; null otherwise.
  final String? toAccountId;
  final PayMethod method;
  final PurposeType purpose;

  /// The calendar day it happened (local), shown and grouped by this.
  final DateTime occurredOn;
  final String? categoryId;
  final String? note;

  /// Who or where (TXN-05): a person, shop or place.
  final String? counterparty;

  /// Normalised tags ([TagText]).
  final List<String> tags;

  /// Own name for an `other` method; always null for the built-in ones.
  final String? methodLabel;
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
    this.toAccountId,
    this.categoryId,
    this.note = '',
    this.counterparty = '',
    this.tags = const [],
    this.methodLabel = '',
  });

  static const int maxNote = 500;
  static const int maxMethodLabel = 40;
  static const int maxCounterparty = 100;

  final EntryType type;
  final String amountText;

  /// The chosen account's currency.
  final Currency currency;
  final String? accountId;
  final String? toAccountId;
  final PayMethod method;
  final PurposeType purpose;
  final DateTime occurredOn;
  final String? categoryId;
  final String note;
  final String counterparty;
  final List<String> tags;
  final String methodLabel;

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
      if (type == EntryType.transfer && toAccountId == null)
        'toAccount': EntryFieldError.toAccountRequired
      else if (type == EntryType.transfer && toAccountId == accountId)
        'toAccount': EntryFieldError.sameAccount,
      if (note.trim().length > maxNote) 'note': EntryFieldError.noteTooLong,
      if (counterparty.trim().length > maxCounterparty)
        'counterparty': EntryFieldError.counterpartyTooLong,
      if (TagText.clean(tags).length > TagText.maxPerEntry)
        'tags': EntryFieldError.tooManyTags
      else if (TagText.clean(tags).any((t) => t.length > TagText.maxLength))
        'tags': EntryFieldError.tagTooLong,
      if (method == PayMethod.other && methodLabel.trim().length > maxMethodLabel)
        'method': EntryFieldError.methodLabelTooLong,
    };
  }

  EntryInput? validate() {
    if (errors().isNotEmpty) return null;
    final note = this.note.trim();
    final counterparty = this.counterparty.trim();
    return EntryInput(
      type: type,
      amount: Money.tryParse(amountText, currency)!,
      accountId: accountId!,
      method: method,
      // Purpose (spent / saved / given) describes money going out; income and transfers stay
      // `spend`, and only transfers have a destination and never a category.
      purpose: type == EntryType.expense ? purpose : PurposeType.spend,
      occurredOn: DateTime(occurredOn.year, occurredOn.month, occurredOn.day),
      toAccountId: type == EntryType.transfer ? toAccountId : null,
      categoryId: type == EntryType.transfer ? null : categoryId,
      note: note.isEmpty ? null : note,
      counterparty: counterparty.isEmpty ? null : counterparty,
      tags: TagText.clean(tags),
      methodLabel: method == PayMethod.other && methodLabel.trim().isNotEmpty
          ? methodLabel.trim().replaceAll(RegExp(r'\s+'), ' ')
          : null,
    );
  }
}

/// `YYYY-MM-DD` for a local calendar day (what `occurred_on` stores).
String isoDate(DateTime day) =>
    '${day.year.toString().padLeft(4, '0')}-${day.month.toString().padLeft(2, '0')}-'
    '${day.day.toString().padLeft(2, '0')}';
