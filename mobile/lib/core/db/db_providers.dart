import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_database.dart';
import 'daos/accounts_dao.dart';
import 'daos/budgets_dao.dart';
import 'daos/categories_dao.dart';
import 'daos/insights_dao.dart';
import 'daos/profiles_dao.dart';
import 'daos/settings_dao.dart';
import 'daos/transactions_dao.dart';

/// The local database. Tests override this with an in-memory database.
final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase.open();
  ref.onDispose(db.close);
  return db;
});

final settingsDaoProvider = Provider<SettingsDao>(
  (ref) => ref.watch(appDatabaseProvider).settingsDao,
);

final profilesDaoProvider = Provider<ProfilesDao>(
  (ref) => ref.watch(appDatabaseProvider).profilesDao,
);

final accountsDaoProvider = Provider<AccountsDao>(
  (ref) => ref.watch(appDatabaseProvider).accountsDao,
);

final budgetsDaoProvider = Provider<BudgetsDao>((ref) => ref.watch(appDatabaseProvider).budgetsDao);

final insightsDaoProvider = Provider<InsightsDao>(
  (ref) => ref.watch(appDatabaseProvider).insightsDao,
);

final categoriesDaoProvider = Provider<CategoriesDao>(
  (ref) => ref.watch(appDatabaseProvider).categoriesDao,
);

final transactionsDaoProvider = Provider<TransactionsDao>(
  (ref) => ref.watch(appDatabaseProvider).transactionsDao,
);

/// This install's settings (language, theme, onboarding), live from the local database.
final appSettingsProvider = StreamProvider<AppSettingsRow>(
  (ref) => ref.watch(settingsDaoProvider).watch(),
);
