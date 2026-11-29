import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:home_ledger/core/db/app_database.dart';
import 'package:home_ledger/core/db/tables/ledger_enums.dart';
import 'package:home_ledger/features/transactions/presentation/activity_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/db/ledger_fixtures.dart';
import '../../helpers/fake_api.dart';
import '../../helpers/test_app.dart';

const me = ApiFixtures.profileId;
const rent = '00000000-0000-4000-8000-000000000105';

Future<void> checkGuidelines(WidgetTester tester) async {
  await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
  await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
  await expectLater(tester, meetsGuideline(textContrastGuideline));
}

Future<AppDatabase> seeded(WidgetTester tester, String locale) async {
  final db = await pumpApp(tester, savedLocale: locale, signedIn: true);
  await insertAccount(db, 'cash', owner: me, opening: 100000);
  await tester.runAsync(() async {
    await insertTxn(
      db,
      id: 'rent',
      type: TxnType.expense,
      account: 'cash',
      amount: 3000000,
      profile: me,
      category: rent,
    );
    await insertTxn(
      db,
      id: 'salary',
      type: TxnType.income,
      account: 'cash',
      amount: 8000000,
      profile: me,
    );
    await insertTxn(
      db,
      id: 'chai',
      type: TxnType.expense,
      account: 'cash',
      amount: 15000,
      profile: me,
    );
    await (db.update(db.transactions)..where((t) => t.id.equals('chai'))).write(
      const TransactionsCompanion(note: Value('chai with Ali')),
    );
  });
  final menu = locale == 'en' ? 'More options' : 'مزید اختیارات';
  await tester.tap(find.byTooltip(menu));
  await settle(tester);
  await tester.tap(find.text(locale == 'en' ? 'Activity' : 'سرگرمی'));
  await settle(tester);
  expect(find.byType(ActivityScreen), findsOneWidget);
  return db;
}

Future<void> search(WidgetTester tester, String text) async {
  await tester.enterText(find.byType(TextField).first, text);
  await tester.pump(const Duration(milliseconds: 300)); // debounce
  await settle(tester);
}

void main() {
  testWidgets('search matches the note, and a category by its shown name', (tester) async {
    await seeded(tester, 'en');
    expect(find.text('-Rs 150'), findsOneWidget);
    expect(find.text('-Rs 30,000'), findsOneWidget);

    await search(tester, 'ali');
    expect(find.text('-Rs 150'), findsOneWidget);
    expect(find.text('-Rs 30,000'), findsNothing);
    expect(find.text('+Rs 80,000'), findsNothing);

    await search(tester, 'Rent');
    expect(find.text('-Rs 30,000'), findsOneWidget);
    expect(find.text('-Rs 150'), findsNothing);

    await search(tester, 'nothing like this');
    expect(find.text('No entries match'), findsOneWidget);

    await tester.tap(find.byTooltip('Clear search'));
    await settle(tester);
    expect(find.text('-Rs 150'), findsOneWidget);
    expect(find.text('+Rs 80,000'), findsOneWidget);
  });

  testWidgets('filters: type and amount, badge count, clear', (tester) async {
    await seeded(tester, 'en');
    await tester.tap(find.text('Filters'));
    await settle(tester);
    await checkGuidelines(tester);

    await tester.tap(find.widgetWithText(FilterChip, 'Expense'));
    await settle(tester);
    final min = find.widgetWithText(TextField, 'At least');
    await tester.scrollUntilVisible(
      min,
      100,
      scrollable: find
          .descendant(of: find.byType(BottomSheet), matching: find.byType(Scrollable))
          .first,
    );
    await tester.enterText(min, '1,000');
    await tester.tap(find.text('Show results'));
    await settle(tester);

    expect(find.text('Filters, 2 on'), findsOneWidget);
    expect(find.text('-Rs 30,000'), findsOneWidget);
    expect(find.text('-Rs 150'), findsNothing);
    expect(find.text('+Rs 80,000'), findsNothing);

    await tester.tap(find.text('Clear filters'));
    await settle(tester);
    expect(find.text('Filters'), findsOneWidget);
    expect(find.text('-Rs 150'), findsOneWidget);
  });

  testWidgets('Urdu: search by the Urdu category name, filters sheet in RTL', (tester) async {
    await seeded(tester, 'ur');
    await search(tester, 'کرایہ');
    expect(find.textContaining('30,000'), findsOneWidget);
    expect(find.textContaining('150'), findsNothing);

    await tester.tap(find.text('فلٹر'));
    await settle(tester);
    expect(Directionality.of(tester.element(find.text('نتائج دکھائیں'))), TextDirection.rtl);
    await checkGuidelines(tester);
  });

  for (final locale in ['en', 'ur']) {
    testWidgets('filters sheet ($locale) works at 200% text', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.625;
      addTearDown(tester.view.reset);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await seeded(tester, locale);
      expect(tester.takeException(), isNull);
      await tester.tap(find.text(locale == 'en' ? 'Filters' : 'فلٹر'));
      await settle(tester);
      expect(tester.takeException(), isNull);
    });
  }
}
