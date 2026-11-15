import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:uuid/uuid.dart';

import 'daos/profiles_dao.dart';
import 'daos/settings_dao.dart';
import 'tables/app_settings.dart';
import 'tables/profiles.dart';

part 'app_database.g.dart';

/// The app's local database: the source of truth for every screen (offline-first).
///
/// Schema changes: bump [schemaVersion], add a step to [migration], then run
/// `dart run drift_dev make-migrations` to snapshot the schema and generate the upgrade test.
@DriftDatabase(tables: [Profiles, AppSettings], daos: [ProfilesDao, SettingsDao])
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  /// The on-device database file.
  factory AppDatabase.open() => AppDatabase(driftDatabase(name: 'home_ledger'));

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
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
