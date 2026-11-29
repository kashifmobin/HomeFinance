import 'package:drift/drift.dart';

import '../app_database.dart';
import '../seed/system_categories.dart';
import '../tables/categories.dart';
import '../tables/ledger_enums.dart';

part 'categories_dao.g.dart';

/// Category queries. Soft-deleted rows are never returned to the UI.
@DriftAccessor(tables: [Categories])
class CategoriesDao extends DatabaseAccessor<AppDatabase> with _$CategoriesDaoMixin {
  CategoriesDao(super.attachedDatabase);

  /// Categories a profile can pick for [kind]: the system defaults (in seed order) followed by
  /// the profile's own, leaving out archived ones.
  Stream<List<CategoryRow>> watchPickable(String profileId, CategoryKind kind) =>
      (select(categories)
            ..where(
              (c) =>
                  c.kind.equalsValue(kind) &
                  c.deletedAt.isNull() &
                  c.archivedAt.isNull() &
                  (c.isSystem.equals(true) | c.ownerProfileId.equals(profileId)),
            )
            ..orderBy([
              (c) => OrderingTerm.desc(c.isSystem),
              (c) => OrderingTerm.asc(c.createdAt),
              (c) => OrderingTerm.asc(c.id),
            ]))
          .watch();

  /// Every category the profile can see, archived ones included (for labelling history).
  Stream<List<CategoryRow>> watchVisible(String profileId) =>
      (select(categories)..where(
            (c) =>
                c.deletedAt.isNull() &
                (c.isSystem.equals(true) | c.ownerProfileId.equals(profileId)),
          ))
          .watch();

  Future<CategoryRow?> findById(String id) =>
      (select(categories)..where((c) => c.id.equals(id) & c.deletedAt.isNull())).getSingleOrNull();

  Future<CategoryRow?> findBySystemKey(String key) => (select(
    categories,
  )..where((c) => c.systemKey.equals(key) & c.deletedAt.isNull())).getSingleOrNull();

  Future<void> insertCategory(CategoriesCompanion row) => into(categories).insert(row);

  /// Adds any missing default categories (fixed ids, so it is safe to run again and matches
  /// the rows the server already has). Existing rows, including edited ones, are left alone.
  Future<void> insertSystemDefaults(DateTime now) => batch((b) {
    b.insertAll(categories, [
      for (final c in systemCategories)
        CategoriesCompanion.insert(
          id: c.id,
          systemKey: Value(c.key),
          name: c.name,
          kind: c.kind,
          purpose: Value(c.purpose),
          isSystem: const Value(true),
          createdAt: now,
          updatedAt: now,
        ),
    ], mode: InsertMode.insertOrIgnore);
  });
}
