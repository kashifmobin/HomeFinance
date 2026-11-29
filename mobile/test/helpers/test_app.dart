import 'package:dio/dio.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:home_ledger/app/app.dart';
import 'package:home_ledger/app/config/app_config.dart';
import 'package:home_ledger/core/api/api_providers.dart';
import 'package:home_ledger/core/db/app_database.dart';
import 'package:home_ledger/core/db/db_providers.dart';
import 'package:home_ledger/core/db/tables/profiles.dart';
import 'package:home_ledger/core/launch/launch_sources.dart';
import 'package:home_ledger/core/notifications/nudge_scheduler.dart';
import 'package:home_ledger/features/app_lock/data/biometric_auth.dart';
import 'package:home_ledger/features/app_lock/domain/app_lock_controller.dart';
import 'package:home_ledger/features/auth/data/google_id_token_source.dart';
import 'package:home_ledger/features/backup/data/file_handoff.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../core/db/test_database.dart';
import 'app_lock_fakes.dart';
import 'fake_api.dart';
import 'fake_nudge.dart';

/// Secure-storage contents for a signed-in session whose access token is still valid.
Map<String, String> signedInTokens() => {
  'auth.access_token': 'access-0',
  'auth.access_expires_at': DateTime.now()
      .toUtc()
      .add(const Duration(minutes: 15))
      .toIso8601String(),
  'auth.refresh_token': 'refresh-0',
  'auth.refresh_expires_at': DateTime.now().toUtc().add(const Duration(days: 30)).toIso8601String(),
};

void mockPlatform({Map<String, String> secure = const {}}) {
  FlutterSecureStorage.setMockInitialValues(Map.of(secure));
  PackageInfo.setMockInitialValues(
    appName: 'Home Ledger',
    packageName: 'com.homeledger.app.dev',
    version: '0.1.0',
    buildNumber: '1',
    buildSignature: '',
  );
}

/// Pumps the whole app on a fresh in-memory database and a [FakeApi] (no real network).
/// [nudge] records reminder scheduling. [savedLocale] null = first launch (language screen). [signedIn] stores a session and profile.
/// [secure] adds secure-storage values (e.g. `lockedStorage`); [biometric] defaults to a phone
/// without fingerprint or face; [clock] drives the app-lock timers.
Future<AppDatabase> pumpApp(
  WidgetTester tester, {
  String? savedLocale,
  bool signedIn = false,
  FakeApi? api,
  GoogleIdTokenSource? google,
  Map<String, String> secure = const {},
  BiometricAuth? biometric,
  DateTime Function()? clock,
  FakeNudgeScheduler? nudge,
  FakeLaunchSources? launch,
  FileHandoff? files,
}) async {
  final db = openTestDatabase();
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox.shrink()); // dispose the app before closing the db
    await tester.pump(const Duration(seconds: 1)); // let drift finish cancelling its streams
    // Close inside the fake-async zone the db was used in (closing under runAsync never completes).
    final closing = db.close();
    await tester.pump(const Duration(seconds: 1));
    await closing;
  });
  if (savedLocale != null) await db.settingsDao.setLocale(savedLocale);
  if (signedIn) {
    final now = DateTime.utc(2026, 11, 15);
    await db.profilesDao.upsertFromServer(
      ProfilesCompanion.insert(
        id: ApiFixtures.profileId,
        kind: ProfileKind.user,
        displayName: 'Ayesha',
        createdAt: now,
        updatedAt: now,
        userId: const Value(ApiFixtures.userId),
      ),
    );
    await db.settingsDao.setCurrentProfile(ApiFixtures.profileId);
  }
  mockPlatform(secure: {if (signedIn) ...signedInTokens(), ...secure});

  final fake = api ?? FakeApi();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        appConfigProvider.overrideWithValue(
          const AppConfig(flavor: AppFlavor.dev, apiBaseUrl: 'http://localhost:3000'),
        ),
        appDatabaseProvider.overrideWithValue(db),
        publicDioProvider.overrideWithValue(
          Dio(BaseOptions(baseUrl: 'http://localhost:3000'))..httpClientAdapter = fake,
        ),
        googleIdTokenSourceProvider.overrideWithValue(google),
        pinStoreProvider.overrideWith((ref) => fastPinStore()),
        biometricAuthProvider.overrideWithValue(biometric ?? FakeBiometric(available: false)),
        if (clock != null) appLockClockProvider.overrideWithValue(clock),
        nudgeSchedulerProvider.overrideWithValue(nudge ?? FakeNudgeScheduler()),
        launchSourcesProvider.overrideWithValue(launch ?? FakeLaunchSources()),
        if (files != null) fileHandoffProvider.overrideWithValue(files),
      ],
      child: const HomeLedgerApp(),
    ),
  );
  await settle(tester);
  return db;
}

/// Lets database streams deliver (real async), then finishes animations.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 3; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 10)));
    await tester.pumpAndSettle();
  }
}
