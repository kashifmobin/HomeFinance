import 'package:drift/drift.dart';

import 'profiles.dart';
import 'transactions.dart';

/// Tags on a transaction (TXN-05), e.g. "eid", "school". Synced like any other table.
///
/// Tags are stored normalised (trimmed, lower-case, no leading `#`; `TagText.normalise`).
/// Removing a tag soft-deletes its row; adding it again inserts a new row, so at most one live
/// row exists per (transaction, tag).
@DataClassName('TransactionTagRow')
@TableIndex.sql(
  'CREATE UNIQUE INDEX transaction_tags_live_key ON transaction_tags '
  '(transaction_id, tag) WHERE deleted_at IS NULL',
)
@TableIndex.sql(
  'CREATE INDEX transaction_tags_profile_tag_idx ON transaction_tags '
  '(profile_id, tag) WHERE deleted_at IS NULL',
)
class TransactionTags extends Table {
  TextColumn get id => text()(); // UUID generated on the device
  TextColumn get transactionId => text().references(Transactions, #id)();

  /// The transaction's profile, so tag queries filter by owner without a join.
  TextColumn get profileId => text().references(Profiles, #id)();
  TextColumn get tag => text().withLength(min: 1, max: 30)();

  // Sync columns (DATA_MODEL.md).
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();
  TextColumn get deviceId => text().nullable()();
  IntColumn get version => integer().withDefault(const Constant(1))();
  Int64Column get serverSeq => int64().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}
