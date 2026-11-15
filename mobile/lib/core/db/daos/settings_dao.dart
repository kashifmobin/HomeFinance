import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/app_settings.dart';

part 'settings_dao.g.dart';

/// Reads and writes the single settings row. The row is created when the database opens.
@DriftAccessor(tables: [AppSettings])
class SettingsDao extends DatabaseAccessor<AppDatabase> with _$SettingsDaoMixin {
  SettingsDao(super.attachedDatabase);

  SimpleSelectStatement<$AppSettingsTable, AppSettingsRow> get _row =>
      select(appSettings)..where((s) => s.id.equals(1));

  Stream<AppSettingsRow> watch() => _row.watchSingle();

  Future<AppSettingsRow> get() => _row.getSingle();

  Future<String> installId() async => (await get()).installId;

  /// `en`, `ur`, or null to follow the phone.
  Future<void> setLocale(String? locale) => _update(AppSettingsCompanion(locale: Value(locale)));

  Future<void> setThemeMode(AppThemeMode mode) =>
      _update(AppSettingsCompanion(themeMode: Value(mode)));

  Future<void> markOnboardingComplete(DateTime at) =>
      _update(AppSettingsCompanion(onboardingCompletedAt: Value(at.toUtc())));

  Future<void> setCurrentProfile(String? profileId) =>
      _update(AppSettingsCompanion(currentProfileId: Value(profileId)));

  Future<void> _update(AppSettingsCompanion changes) async {
    await (update(appSettings)..where((s) => s.id.equals(1))).write(changes);
  }
}
