import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:home_ledger/core/db/app_database.dart';
import 'package:home_ledger/core/db/tables/ledger_enums.dart';
import 'package:home_ledger/features/insights/presentation/insights_screen.dart';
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

Future<AppDatabase> seeded(WidgetTester tester, String locale) async {
  final db = await pumpApp(tester, savedLocale: locale, signedIn: true);
  await insertAccount(db, 'cash', owner: me, opening: 1000000);
  await insertTxn(
    db,
    type: TxnType.income,
    account: 'cash',
    amount: 500000,
    profile: me,
    on: today(),
  );
  await insertTxn(
    db,
    type: TxnType.expense,
    account: 'cash',
    amount: 30000,
    profile: me,
    on: today(),
    category: food,
  );
  final saved = await insertTxn(
    db,
    type: TxnType.expense,
    account: 'cash',
    amount: 10000,
    profile: me,
    on: today(),
  );
  await (db.update(db.transactions)..where((t) => t.id.equals(saved))).write(
    const TransactionsCompanion(purpose: Value(PurposeType.save), note: Value('Gullak')),
  );
  await settle(tester);
  await tester.tap(find.byTooltip(locale == 'en' ? 'More options' : 'مزید اختیارات'));
  await settle(tester);
  await tester.tap(find.text(locale == 'en' ? 'Insights' : 'تجزیہ'));
  await settle(tester);
  expect(find.byType(InsightsScreen), findsOneWidget);
  return db;
}

Finder get _list =>
    find.descendant(of: find.byType(InsightsScreen), matching: find.byType(Scrollable)).first;

void main() {
  testWidgets('split, trend and categories for this month', (tester) async {
    await seeded(tester, 'en');
    expect(find.text('Spent'), findsOneWidget);
    expect(find.text('Rs 300  75%'), findsOneWidget); // 300 of 400 spent
    expect(find.text('Rs 100  25%'), findsOneWidget); // saved
    expect(find.text('Money in: +Rs 5,000   Money out: Rs 400'), findsNothing);
    await tester.scrollUntilVisible(find.text('Food & groceries'), 100, scrollable: _list);
    expect(find.text('Food & groceries'), findsOneWidget);
    await checkGuidelines(tester);
  });

  testWidgets('tap a category to see its entries in Activity', (tester) async {
    await seeded(tester, 'en');
    final row = find.text('Food & groceries');
    await tester.scrollUntilVisible(row, 100, scrollable: _list);
    await tester.ensureVisible(row);
    await tester.pumpAndSettle();
    await tester.tap(row);
    await settle(tester);
    expect(find.byType(ActivityScreen), findsOneWidget);
    expect(find.text('Filters, 3 on'), findsOneWidget);
    expect(find.text('-Rs 300'), findsOneWidget);
    expect(find.text('-Rs 100'), findsNothing);
  });

  testWidgets('previous period is empty; next is off for the current one', (tester) async {
    await seeded(tester, 'en');
    final next = tester.widget<IconButton>(find.widgetWithIcon(IconButton, Icons.chevron_right));
    expect(next.onPressed, isNull);
    await tester.tap(find.byTooltip('Previous period'));
    await settle(tester);
    expect(find.text('No spending in this period'), findsWidgets);
  });

  testWidgets('Urdu: right to left', (tester) async {
    await seeded(tester, 'ur');
    expect(Directionality.of(tester.element(find.byType(InsightsScreen))), TextDirection.rtl);
    expect(find.text('خرچ، بچت اور خیرات'), findsOneWidget);
    await checkGuidelines(tester);
  });

  for (final locale in ['en', 'ur']) {
    testWidgets('Insights ($locale) works at 200% text', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.625;
      addTearDown(tester.view.reset);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await seeded(tester, locale);
      await tester.drag(_list, const Offset(0, -3000));
      await settle(tester);
      expect(tester.takeException(), isNull);
    });
  }
}
