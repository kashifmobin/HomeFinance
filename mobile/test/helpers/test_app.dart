import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:home_ledger/app/app.dart';
import 'package:home_ledger/app/config/app_config.dart';
import 'package:home_ledger/core/db/app_database.dart';
import 'package:home_ledger/core/db/db_providers.dart';
import 'package:material_ui/material_ui.dart';

import '../core/db/test_database.dart';

/// Pumps the whole app on a fresh in-memory database. [savedLocale] is written to settings first
/// (null = first launch, so the language screen shows).
Future<AppDatabase> pumpApp(WidgetTester tester, {String? savedLocale}) async {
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
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        appConfigProvider.overrideWithValue(
          const AppConfig(flavor: AppFlavor.dev, apiBaseUrl: 'http://localhost:3000'),
        ),
        appDatabaseProvider.overrideWithValue(db),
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
