import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:uuid/uuid.dart';

import 'app_database.steps.dart';
import 'daos/accounts_dao.dart';
import 'daos/budgets_dao.dart';
import 'daos/categories_dao.dart';
import 'daos/insights_dao.dart';
import 'daos/profiles_dao.dart';
import 'daos/settings_dao.dart';
import 'daos/transactions_dao.dart';
import 'seed/system_categories.dart';
import 'tables/accounts.dart';
import 'tables/app_settings.dart';
import 'tables/budgets.dart';
import 'tables/categories.dart';
import 'tables/ledger_enums.dart';
import 'tables/profiles.dart';
import 'tables/transaction_tags.dart';
import 'tables/transactions.dart';

part 'app_database.g.dart';

/// The app's local database: the source of truth for every screen (offline-first).
///
/// Schema changes: bump [schemaVersion], run `dart run drift_dev make-migrations` to snapshot
/// the schema and regenerate `app_database.steps.dart` and the upgrade tests, then add the
/// `fromNToN+1` step to [migration].
///
/// History: v1 profiles + app_settings (Phase 0). v2 accounts, categories (with the default
/// set), transactions (Phase 1). v3 transaction_tags (Phase 1). v4 transactions.method_label (Phase 1). v5 accounts.reconciled_at (Phase 1). v6 budgets (Phase 1). v7 app_settings.nudge_minutes (Phase 1).
@DriftDatabase(
  tables: [Profiles, AppSettings, Accounts, Categories, Transactions, TransactionTags, Budgets],
  daos: [
    ProfilesDao,
    SettingsDao,
    AccountsDao,
    CategoriesDao,
    TransactionsDao,
    BudgetsDao,
    InsightsDao,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor, {DateTime Function()? clock}) : _clock = clock ?? DateTime.now;

  /// The on-device database file.
  factory AppDatabase.open() => AppDatabase(driftDatabase(name: 'home_ledger'));

  final DateTime Function() _clock;

  @override
  int get schemaVersion => 7;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      await categoriesDao.insertSystemDefaults(_clock().toUtc());
    },
    onUpgrade: (m, from, to) async {
      // Foreign keys are checked after the upgrade (beforeOpen turns them back on).
      await customStatement('PRAGMA foreign_keys = OFF');
      await transaction(
        () => m.runMigrationSteps(
          from: from,
          to: to,
          steps: migrationSteps(
            from1To2: (m, schema) async {
              await m.createTable(schema.accounts);
              await m.createTable(schema.categories);
              await m.createTable(schema.transactions);
              for (final index in [
                schema.accountsOwnerProfileIdIdx,
                schema.categoriesOwnerProfileIdIdx,
                schema.transactionsProfileOccurredIdx,
                schema.transactionsAccountIdIdx,
                schema.transactionsToAccountIdIdx,
                schema.transactionsCategoryIdIdx,
                schema.transactionsAccountExternalRefKey,
              ]) {
                await m.create(index);
              }
              // Plain SQL on v2 columns only, so this step keeps working after later schema
              // changes to `categories`.
              final now = _clock().toUtc().toIso8601String();
              for (final c in systemCategories) {
                await customStatement(
                  'INSERT OR IGNORE INTO categories (id, system_key, name, kind, purpose, '
                  'is_system, created_at, updated_at, version) VALUES (?, ?, ?, ?, ?, 1, ?, ?, 1)',
                  [c.id, c.key, c.name, c.kind.name, c.purpose.name, now, now],
                );
              }
            },
            from2To3: (m, schema) async {
              await m.createTable(schema.transactionTags);
              await m.create(schema.transactionTagsLiveKey);
              await m.create(schema.transactionTagsProfileTagIdx);
            },
            from3To4: (m, schema) async {
              await m.addColumn(schema.transactions, schema.transactions.methodLabel);
            },
            from4To5: (m, schema) async {
              await m.addColumn(schema.accounts, schema.accounts.reconciledAt);
            },
            from5To6: (m, schema) async {
              await m.createTable(schema.budgets);
              await m.create(schema.budgetsLiveKey);
            },
            from6To7: (m, schema) async {
              await m.addColumn(schema.appSettings, schema.appSettings.nudgeMinutes);
            },
          ),
        ),
      );
      final broken = await customSelect('PRAGMA foreign_key_check').get();
      if (broken.isNotEmpty) {
        throw StateError('Foreign key check failed after upgrading from v$from to v$to');
      }
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
      // The single settings row, with this install's id. No-op if it already exists.
      await into(appSettings).insert(
        AppSettingsCompanion.insert(id: const Value(1), installId: const Uuid().v4()),
        mode: InsertMode.insertOrIgnore,
      );
    },
  );
}
