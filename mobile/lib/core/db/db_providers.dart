import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_database.dart';
import 'daos/profiles_dao.dart';
import 'daos/settings_dao.dart';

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

/// This install's settings (language, theme, onboarding), live from the local database.
final appSettingsProvider = StreamProvider<AppSettingsRow>(
  (ref) => ref.watch(settingsDaoProvider).watch(),
);
