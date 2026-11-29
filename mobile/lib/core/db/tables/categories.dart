import 'package:drift/drift.dart';

import 'ledger_enums.dart';
import 'profiles.dart';

/// Expense and income categories (DATA_MODEL.md `categories`). Synced.
///
/// System (default) categories have no owner and a `system_key`; the app shows their name in
/// the current language from the .arb files by key, and `name` is the English fallback. They
/// have fixed ids shared with the server (`shared/system_categories.json`). A user's own
/// categories have an owner, no key, and show `name` as typed.
@DataClassName('CategoryRow')
@TableIndex(name: 'categories_owner_profile_id_idx', columns: {#ownerProfileId})
class Categories extends Table {
  TextColumn get id => text()(); // UUID
  TextColumn get ownerProfileId => text().nullable().references(Profiles, #id)();
  TextColumn get parentId => text().nullable().references(Categories, #id)();
  TextColumn get systemKey => text().nullable().unique()();
  TextColumn get name => text().withLength(min: 1, max: 60)();
  TextColumn get kind => textEnum<CategoryKind>()();
  TextColumn get icon => text().nullable()();
  TextColumn get color => text().nullable()();
  TextColumn get purpose => textEnum<PurposeType>().withDefault(Constant(PurposeType.spend.name))();
  BoolColumn get isSystem => boolean().withDefault(const Constant(false))();
  DateTimeColumn get archivedAt => dateTime().nullable()();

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
    "CHECK (kind IN ('expense', 'income'))",
    // System rows: no owner, has a key. User rows: an owner, no key.
    'CHECK ((is_system = 1 AND system_key IS NOT NULL AND owner_profile_id IS NULL) OR '
        '(is_system = 0 AND system_key IS NULL AND owner_profile_id IS NOT NULL))',
  ];
}
