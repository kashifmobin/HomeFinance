import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:home_ledger/core/db/app_database.dart';
import 'package:home_ledger/core/db/tables/app_settings.dart';

import 'test_database.dart';

void main() {
  late AppDatabase db;

  setUp(() => db = openTestDatabase());
  tearDown(() => db.close());

  group('SettingsDao', () {
    test('creates one settings row with defaults on first open', () async {
      final s = await db.settingsDao.get();
      expect(s.locale, isNull); // follow the phone
      expect(s.themeMode, AppThemeMode.system);
      expect(s.onboardingCompletedAt, isNull);
      expect(s.currentProfileId, isNull);
      expect(await db.select(db.appSettings).get(), hasLength(1));
    });

    test('install id is a UUID and stays the same across opens', () async {
      final first = await db.settingsDao.installId();
      expect(
        first,
        matches(RegExp(r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$')),
      );
      // beforeOpen runs again on every open; it must not replace the id.
      await db.customStatement('SELECT 1');
      await db
          .into(db.appSettings)
          .insert(
            AppSettingsCompanion.insert(id: const Value(1), installId: 'other'),
            mode: InsertMode.insertOrIgnore,
          );
      expect(await db.settingsDao.installId(), first);
    });

    test('saves language and theme, and notifies watchers', () async {
      final seen = <String?>[];
      final sub = db.settingsDao.watch().listen((s) => seen.add(s.locale));
      await pumpEventQueue();

      await db.settingsDao.setLocale('ur');
      await db.settingsDao.setThemeMode(AppThemeMode.dark);
      await pumpEventQueue();

      final s = await db.settingsDao.get();
      expect(s.locale, 'ur');
      expect(s.themeMode, AppThemeMode.dark);
      expect(seen, containsAllInOrder([null, 'ur']));

      await db.settingsDao.setLocale(null);
      expect((await db.settingsDao.get()).locale, isNull);
      await sub.cancel();
    });

    test('records onboarding completion in UTC and the current profile', () async {
      final at = DateTime.utc(2026, 11, 15, 10, 30);
      await db.settingsDao.markOnboardingComplete(at);
      await db.settingsDao.setCurrentProfile('p-1');
      final s = await db.settingsDao.get();
      expect(s.onboardingCompletedAt?.toUtc(), at);
      expect(s.currentProfileId, 'p-1');
    });

    test('the database rejects a second settings row and unknown languages', () async {
      await expectLater(
        db
            .into(db.appSettings)
            .insert(AppSettingsCompanion.insert(id: const Value(2), installId: 'x')),
        throwsA(isA<Exception>()),
      );
      await expectLater(db.settingsDao.setLocale('fr'), throwsA(isA<Exception>()));
    });
  });
}
