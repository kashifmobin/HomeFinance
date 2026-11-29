import 'package:flutter_test/flutter_test.dart';
import 'package:home_ledger/core/db/app_database.dart';
import 'package:home_ledger/core/db/tables/ledger_enums.dart';
import 'package:home_ledger/features/accounts/presentation/account_form_screen.dart';
import 'package:home_ledger/features/accounts/presentation/accounts_screen.dart';
import 'package:home_ledger/features/home/presentation/home_dashboard.dart';
import 'package:home_ledger/features/transactions/domain/entry_search.dart';
import 'package:home_ledger/features/transactions/presentation/activity_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/db/ledger_fixtures.dart';
import '../../helpers/fake_api.dart';
import '../../helpers/test_app.dart';

const me = ApiFixtures.profileId;
const food = '00000000-0000-4000-8000-000000000101';

Future<void> checkGuidelines(WidgetTester tester) async {
  await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
  await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
  await expectLater(tester, meetsGuideline(textContrastGuideline));
}

String today() => DateTime.now().toIso8601String().substring(0, 10);

/// Cash Rs 10,000 and bank Rs 50,000, salary in, two expenses, a transfer.
Future<AppDatabase> seeded(WidgetTester tester, String locale) async {
  final db = await pumpApp(tester, savedLocale: locale, signedIn: true);
  // Writes run in the test's fake-async zone: under runAsync they can wait forever on the
  // database lock held by Home's live queries, which only advance with fake time.
  await (() async {
    await insertAccount(db, 'cash', owner: me, opening: 1000000);
    await insertAccount(db, 'bank', owner: me, type: AccountType.bank, opening: 5000000);
    await insertTxn(
      db,
      type: TxnType.income,
      account: 'bank',
      amount: 8000000,
      profile: me,
      on: today(),
    );
    await insertTxn(
      db,
      type: TxnType.expense,
      account: 'cash',
      amount: 15000,
      profile: me,
      on: today(),
      category: food,
    );
    await insertTxn(
      db,
      type: TxnType.expense,
      account: 'bank',
      amount: 250000,
      profile: me,
      on: today(),
    );
    await insertTxn(
      db,
      type: TxnType.transfer,
      account: 'bank',
      to: 'cash',
      amount: 500000,
      profile: me,
      on: today(),
    );
  })();
  await settle(tester);
  return db;
}

void main() {
  testWidgets('no accounts: one clear action', (tester) async {
    await pumpApp(tester, savedLocale: 'en', signedIn: true);
    expect(find.byType(HomeDashboard), findsNothing);
    await tester.tap(find.widgetWithText(OutlinedButton, 'Add account'));
    await settle(tester);
    expect(find.byType(AccountFormScreen), findsOneWidget);
  });

  testWidgets('total, this month in and out (transfers excluded), latest entries', (tester) async {
    await seeded(tester, 'en');
    expect(find.byType(HomeDashboard), findsOneWidget);
    // 10,000 + 50,000 + 80,000 − 150 − 2,500 = 137,350 (the transfer moves money only).
    expect(find.text('Rs 137,350'), findsOneWidget);
    expect(find.text('+Rs 80,000'), findsWidgets); // month in, and the salary row
    expect(find.text('Rs 2,650'), findsOneWidget); // month out
    expect(find.text('No budget for this month yet'), findsOneWidget);
    expect(find.text('Food & groceries'), findsOneWidget);
    await checkGuidelines(tester);
  });

  testWidgets('tapping the total opens accounts; See all opens activity', (tester) async {
    await seeded(tester, 'en');
    await tester.tap(find.text('Rs 137,350'));
    await settle(tester);
    expect(find.byType(AccountsScreen), findsOneWidget);
    await tester.pageBack();
    await settle(tester);
    await tester.scrollUntilVisible(
      find.text('See all'),
      100,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('See all'));
    await settle(tester);
    expect(find.byType(ActivityScreen), findsOneWidget);
  });

  testWidgets('budget summary with the categories that need attention', (tester) async {
    final db = await seeded(tester, 'en');
    await (() async {
      final start = monthRange(DateTime.now()).from;
      var n = 0;
      for (final (cat, amount) in [(null, 1000000), (food, 16000)]) {
        await db.budgetsDao.setFrom(
          profileId: me,
          categoryId: cat,
          periodStart: start,
          amount: amount,
          at: DateTime.now(),
          newId: () => 'b${n++}',
        );
      }
    })();
    await settle(tester);
    expect(find.text('Rs 2,650 of Rs 10,000'), findsOneWidget);
    expect(find.text('Rs 7,350 left'), findsOneWidget);
    expect(find.text('1 category is near or over its budget'), findsOneWidget);
  });

  testWidgets('Urdu: right to left', (tester) async {
    await seeded(tester, 'ur');
    expect(Directionality.of(tester.element(find.byType(HomeDashboard))), TextDirection.rtl);
    expect(find.text('آمدنی'), findsOneWidget);
    expect(find.text('حالیہ'), findsOneWidget);
    await checkGuidelines(tester);
  });

  for (final locale in ['en', 'ur']) {
    testWidgets('Home ($locale) works at 200% text', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.625;
      addTearDown(tester.view.reset);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await seeded(tester, locale);
      expect(tester.takeException(), isNull);
    });
  }
}
