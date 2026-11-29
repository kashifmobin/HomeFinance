import 'package:flutter_test/flutter_test.dart';
import 'package:home_ledger/core/db/app_database.dart';
import 'package:home_ledger/core/db/tables/ledger_enums.dart';
import 'package:home_ledger/features/budgets/presentation/budgets_screen.dart';
import 'package:home_ledger/features/transactions/domain/entry_search.dart';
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

Future<void> openBudgets(WidgetTester tester, {bool urdu = false}) async {
  await tester.tap(find.byTooltip(urdu ? 'مزید اختیارات' : 'More options'));
  await settle(tester);
  await tester.tap(find.text(urdu ? 'بجٹ' : 'Budgets'));
  await settle(tester);
  expect(find.byType(BudgetsScreen), findsOneWidget);
}

Future<void> setBudget(AppDatabase db, String? category, int minor) => db.budgetsDao.setFrom(
  profileId: me,
  categoryId: category,
  periodStart: monthRange(DateTime.now()).from,
  amount: minor,
  at: DateTime.now(),
  newId: () => 'b-${category ?? 'total'}',
);

String today() => DateTime.now().toIso8601String().substring(0, 10);

void main() {
  testWidgets('set a monthly total, then a category budget', (tester) async {
    final db = await pumpApp(tester, savedLocale: 'en', signedIn: true);
    await openBudgets(tester);
    expect(find.text("Plan this month's spending"), findsOneWidget);
    await checkGuidelines(tester);

    await tester.tap(find.text('Set a monthly budget'));
    await settle(tester);
    await tester.enterText(find.byType(TextField), '50,000');
    await tester.tap(find.text('Save budget'));
    await settle(tester);
    expect(find.text('Budget saved'), findsOneWidget);
    expect(find.text('Monthly total'), findsOneWidget);
    expect(find.text('Rs 0 of Rs 50,000'), findsOneWidget);
    expect(find.text('Rs 50,000 left'), findsOneWidget);

    await tester.tap(find.text('Add category budget'));
    await settle(tester);
    await tester.tap(find.text('Food & groceries'));
    await settle(tester);
    await tester.enterText(find.byType(TextField), '12000');
    await tester.tap(find.text('Save budget'));
    await settle(tester);
    expect(find.text('Rs 0 of Rs 12,000'), findsOneWidget);
    final rows = await db.select(db.budgets).get();
    expect({for (final r in rows) r.categoryId: r.amount}, {null: 5000000, food: 1200000});
    await checkGuidelines(tester);
  });

  testWidgets('progress states: under, near, over', (tester) async {
    final db = await pumpApp(tester, savedLocale: 'en', signedIn: true);
    await insertAccount(db, 'cash', owner: me);
    await tester.runAsync(() async {
      await setBudget(db, null, 1000000); // Rs 10,000
      await setBudget(db, food, 100000); // Rs 1,000
      await insertTxn(
        db,
        type: TxnType.expense,
        account: 'cash',
        amount: 85000,
        profile: me,
        category: food,
        on: today(),
      );
    });
    await openBudgets(tester);
    expect(find.text('85% used, Rs 150 left'), findsOneWidget); // food: near
    expect(find.text('Rs 9,150 left'), findsOneWidget); // total: under

    await tester.runAsync(
      () => insertTxn(
        db,
        type: TxnType.expense,
        account: 'cash',
        amount: 30000,
        profile: me,
        category: food,
        on: today(),
      ),
    );
    await settle(tester);
    expect(find.text('Over by Rs 150'), findsOneWidget);
  });

  testWidgets('remove a budget', (tester) async {
    final db = await pumpApp(tester, savedLocale: 'en', signedIn: true);
    await tester.runAsync(() => setBudget(db, null, 1000000));
    await openBudgets(tester);
    await tester.tap(find.text('Monthly total'));
    await settle(tester);
    await tester.tap(find.text('Remove budget'));
    await settle(tester);
    expect(find.text('Budget removed'), findsOneWidget);
    expect(find.text("Plan this month's spending"), findsOneWidget);
  });

  testWidgets('saving an expense that nears a budget shows a warning (BUD-02)', (tester) async {
    final db = await pumpApp(tester, savedLocale: 'en', signedIn: true);
    await insertAccount(db, 'cash', owner: me, opening: 1000000);
    await tester.runAsync(() async {
      await setBudget(db, food, 100000); // Rs 1,000
      await insertTxn(
        db,
        type: TxnType.expense,
        account: 'cash',
        amount: 1,
        profile: me,
        category: food,
        on: today(),
      );
    });
    // Quick add starts from the last expense: cash, Food & groceries.
    await tester.tap(find.text('Add entry'));
    await settle(tester);
    for (final d in ['9', '0', '0']) {
      await tester.tap(find.widgetWithText(TextButton, d).last);
    }
    await settle(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await settle(tester);
    expect(
      find.text("Expense saved\nFood & groceries: 90% of this month's budget used"),
      findsOneWidget,
    );
  });

  testWidgets('no warning when budgets are fine', (tester) async {
    final db = await pumpApp(tester, savedLocale: 'en', signedIn: true);
    await insertAccount(db, 'cash', owner: me);
    await tester.runAsync(() => setBudget(db, null, 10000000));
    await tester.tap(find.text('Add entry'));
    await settle(tester);
    await tester.tap(find.widgetWithText(TextButton, '5').last);
    await settle(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await settle(tester);
    expect(find.text('Expense saved'), findsOneWidget);
  });

  testWidgets('Urdu: right-to-left budgets', (tester) async {
    final db = await pumpApp(tester, savedLocale: 'ur', signedIn: true);
    await tester.runAsync(() => setBudget(db, null, 1000000));
    await openBudgets(tester, urdu: true);
    expect(Directionality.of(tester.element(find.byType(BudgetsScreen))), TextDirection.rtl);
    expect(find.text('مہینے کا کل'), findsOneWidget);
    await checkGuidelines(tester);
  });

  for (final locale in ['en', 'ur']) {
    testWidgets('budgets ($locale) work at 200% text', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.625;
      addTearDown(tester.view.reset);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final db = await pumpApp(tester, savedLocale: locale, signedIn: true);
      await tester.runAsync(() async {
        await setBudget(db, null, 123456789);
        await setBudget(db, food, 100000);
      });
      await openBudgets(tester, urdu: locale == 'ur');
      expect(tester.takeException(), isNull);
    });
  }
}
