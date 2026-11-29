import 'package:drift/drift.dart';

import 'categories.dart';
import 'profiles.dart';

/// Monthly budgets (DATA_MODEL.md `budgets`, BUD-01). Synced.
///
/// A row applies from its `period_start` month onwards until a later row for the same
/// profile and category (null = the month's total) takes over, so a budget repeats every
/// month and changing it from a month leaves earlier months as they were. `amount = 0` means
/// "no budget from this month on".
@DataClassName('BudgetRow')
@TableIndex.sql(
  'CREATE UNIQUE INDEX budgets_live_key ON budgets '
  "(profile_id, COALESCE(category_id, ''), period_start) WHERE deleted_at IS NULL",
)
class Budgets extends Table {
  TextColumn get id => text()(); // UUID generated on the device
  TextColumn get profileId => text().references(Profiles, #id)();

  /// Family budgets (BUD-04, Phase 3); FK added with `families`.
  TextColumn get familyId => text().nullable()();

  /// Null = the total budget for the month.
  TextColumn get categoryId => text().nullable().references(Categories, #id)();

  /// First day of the month it starts, `YYYY-MM-01`.
  TextColumn get periodStart => text().withLength(min: 10, max: 10)();

  /// Minor units in the profile's currency; 0 = no budget from this month.
  IntColumn get amount => integer()();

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
    'CHECK (amount BETWEEN 0 AND 1000000000000000)',
    "CHECK (substr(period_start, 9, 2) = '01')",
  ];
}
