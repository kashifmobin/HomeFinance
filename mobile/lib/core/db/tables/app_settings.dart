import 'package:drift/drift.dart';

/// Theme choice; `system` follows the phone.
enum AppThemeMode { system, light, dark }

/// Settings for this install only. Never synced. Exactly one row (id = 1).
@DataClassName('AppSettingsRow')
class AppSettings extends Table {
  IntColumn get id => integer()();

  /// Random UUID created once per install; sent as `deviceId` when signing in.
  TextColumn get installId => text()();

  /// `en` or `ur`; null = follow the phone's language.
  TextColumn get locale => text().nullable()();
  TextColumn get themeMode =>
      textEnum<AppThemeMode>().withDefault(Constant(AppThemeMode.system.name))();
  DateTimeColumn get onboardingCompletedAt => dateTime().nullable()();

  /// The signed-in user's own profile (null when signed out).
  TextColumn get currentProfileId => text().nullable()();

  /// Evening reminder time as minutes after midnight (FAST-06); null = off. v7.
  IntColumn get nudgeMinutes => integer().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<String> get customConstraints => [
    'CHECK (id = 1)',
    "CHECK (locale IS NULL OR locale IN ('en', 'ur'))",
  ];
}
