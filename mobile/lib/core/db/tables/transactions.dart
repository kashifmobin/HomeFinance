import 'package:drift/drift.dart';

import 'accounts.dart';
import 'categories.dart';
import 'ledger_enums.dart';
import 'profiles.dart';

/// A money movement (DATA_MODEL.md `transactions`). Synced.
///
/// `amount` is integer minor units. It is positive for every type except `adjustment`, which is
/// signed (a reconciliation can raise or lower a balance) and never zero. A `transfer` moves
/// `amount` from `account_id` to `to_account_id` and is not income or expense.
@DataClassName('TransactionRow')
@TableIndex.sql(
  'CREATE INDEX transactions_profile_occurred_idx ON transactions '
  '(profile_id, occurred_on DESC) WHERE deleted_at IS NULL',
)
@TableIndex(name: 'transactions_account_id_idx', columns: {#accountId})
@TableIndex(name: 'transactions_to_account_id_idx', columns: {#toAccountId})
@TableIndex(name: 'transactions_category_id_idx', columns: {#categoryId})
@TableIndex.sql(
  'CREATE UNIQUE INDEX transactions_account_external_ref_key ON transactions '
  '(account_id, external_ref) WHERE external_ref IS NOT NULL',
)
class Transactions extends Table {
  TextColumn get id => text()(); // UUID generated on the device

  /// Whose money.
  @ReferenceName('ownTransactions')
  TextColumn get profileId => text().references(Profiles, #id)();
  TextColumn get type => textEnum<TxnType>()();
  @ReferenceName('transactions')
  TextColumn get accountId => text().references(Accounts, #id)();

  /// Destination of a transfer; null for every other type.
  @ReferenceName('incomingTransfers')
  TextColumn get toAccountId => text().nullable().references(Accounts, #id)();
  IntColumn get amount => integer()();
  TextColumn get currency => text().withLength(min: 3, max: 3).withDefault(const Constant('PKR'))();

  /// Calendar date `YYYY-MM-DD` in the user's time zone (what reports group by).
  TextColumn get occurredOn => text().withLength(min: 10, max: 10)();
  DateTimeColumn get occurredAt => dateTime()();
  TextColumn get method =>
      text().map(const PayMethodConverter()).withDefault(Constant(PayMethod.cash.dbValue))();

  /// The person's own name for an `other` method ("Meezan app"); null otherwise (v4).
  TextColumn get methodLabel => text().nullable()();

  /// Null = uncategorised (allowed; fixed later, UX_FLOWS.md quick add).
  TextColumn get categoryId => text().nullable().references(Categories, #id)();
  TextColumn get purpose => textEnum<PurposeType>().withDefault(Constant(PurposeType.spend.name))();

  /// The "why". Never logged.
  TextColumn get note => text().nullable()();

  /// Merchant / person / who gave.
  TextColumn get counterparty => text().nullable()();

  // Links to tables that arrive later; their foreign keys are added with those tables.
  TextColumn get occasionId => text().nullable()();
  TextColumn get goalId => text().nullable()();
  TextColumn get billId => text().nullable()();
  TextColumn get loanId => text().nullable()();
  TextColumn get recurringId => text().nullable()();

  TextColumn get visibility =>
      textEnum<Visibility>().withDefault(Constant(Visibility.private.name))();

  /// manual | pasted_text | shared_text | recurring | voice | import
  TextColumn get source => text().withDefault(const Constant('manual'))();
  TextColumn get externalRef => text().nullable()();
  TextColumn get institution => text().nullable()();
  TextColumn get importBatchId => text().nullable()();
  TextColumn get dedupeHash => text().nullable()();
  TextColumn get attachmentPath => text().nullable()();

  /// Who entered it, e.g. a parent entering for a child.
  @ReferenceName('enteredTransactions')
  TextColumn get createdBy => text().nullable().references(Profiles, #id)();

  // Sync columns (DATA_MODEL.md).
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();
  TextColumn get deviceId => text().nullable()();
  IntColumn get version => integer().withDefault(const Constant(1))();
  Int64Column get serverSeq => int64().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<String> get customConstraints => [
    "CHECK (amount > 0 OR (type = 'adjustment' AND amount <> 0))",
    'CHECK (amount BETWEEN -1000000000000000 AND 1000000000000000)',
    "CHECK (type <> 'transfer' OR (to_account_id IS NOT NULL AND to_account_id <> account_id))",
    "CHECK (type = 'transfer' OR to_account_id IS NULL)",
  ];
}
