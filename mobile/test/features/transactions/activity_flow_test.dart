import 'package:flutter_test/flutter_test.dart';
import 'package:home_ledger/core/db/tables/ledger_enums.dart';
import 'package:home_ledger/features/transactions/presentation/activity_screen.dart';
import 'package:home_ledger/features/transactions/presentation/entry_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/db/ledger_fixtures.dart';
import '../../helpers/fake_api.dart';
import '../../helpers/test_app.dart';

const me = ApiFixtures.profileId;

Future<void> checkGuidelines(WidgetTester tester) async {
  await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
  await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
  await expectLater(tester, meetsGuideline(textContrastGuideline));
}

Future<void> openActivity(
  WidgetTester tester, {
  String menu = 'More options',
  String item = 'Activity',
}) async {
  await tester.tap(find.byTooltip(menu));
  await settle(tester);
  await tester.tap(find.text(item));
  await settle(tester);
  expect(find.byType(ActivityScreen), findsOneWidget);
}

Finder get _form =>
    find.descendant(of: find.byType(EntryScreen), matching: find.byType(Scrollable)).first;

Future<void> tapInForm(WidgetTester tester, Finder target) async {
  await tester.scrollUntilVisible(target, 100, scrollable: _form);
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await settle(tester);
}

void main() {
  testWidgets('empty activity has one action', (tester) async {
    await pumpApp(tester, savedLocale: 'en', signedIn: true);
    await openActivity(tester);
    expect(find.text('No entries yet'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Add entry'), findsOneWidget);
  });

  testWidgets('entries are grouped by day with signed amounts', (tester) async {
    final db = await pumpApp(tester, savedLocale: 'en', signedIn: true);
    await insertAccount(db, 'cash', owner: me, opening: 100000);
    await insertAccount(db, 'bank', owner: me, type: AccountType.bank);
    await tester.runAsync(() async {
      await insertTxn(
        db,
        type: TxnType.expense,
        account: 'cash',
        amount: 15000,
        profile: me,
        on: '2026-11-02',
        category: '00000000-0000-4000-8000-000000000102',
      );
      await insertTxn(
        db,
        type: TxnType.income,
        account: 'bank',
        amount: 500000,
        profile: me,
        on: '2026-11-02',
      );
      await insertTxn(
        db,
        type: TxnType.transfer,
        account: 'bank',
        to: 'cash',
        amount: 20000,
        profile: me,
        on: '2026-11-01',
      );
    });
    await openActivity(tester);
    expect(find.textContaining('Nov 2'), findsOneWidget);
    expect(find.textContaining('Nov 1'), findsOneWidget);
    expect(find.text('Eating out'), findsOneWidget);
    expect(find.text('-Rs 150'), findsOneWidget);
    expect(find.text('+Rs 5,000'), findsOneWidget);
    expect(find.text('Account bank to Account cash'), findsOneWidget);
    expect(find.text('Rs 200'), findsOneWidget);
    await checkGuidelines(tester);
  });

  testWidgets('edit an entry: amount, who/where and tags', (tester) async {
    final db = await pumpApp(tester, savedLocale: 'en', signedIn: true);
    await insertAccount(db, 'cash', owner: me, opening: 100000);
    await tester.runAsync(
      () => insertTxn(
        db,
        type: TxnType.expense,
        account: 'cash',
        amount: 15000,
        profile: me,
        id: 't-1',
      ),
    );
    await openActivity(tester);
    await tester.tap(find.text('-Rs 150'));
    await settle(tester);
    expect(find.text('Edit entry'), findsOneWidget);
    expect(find.text('150'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, '250');
    final who = find.widgetWithText(TextField, 'Who or where (optional)');
    await tester.scrollUntilVisible(who, 100, scrollable: _form);
    await tester.enterText(who, 'Ali');
    final tags = find.widgetWithText(TextField, 'Tags (optional)');
    await tester.scrollUntilVisible(tags, 100, scrollable: _form);
    await tester.enterText(tags, 'Eid, family,');
    await settle(tester);
    expect(find.widgetWithText(InputChip, 'eid'), findsOneWidget);
    expect(find.widgetWithText(InputChip, 'family'), findsOneWidget);
    await tapInForm(tester, find.widgetWithText(FilledButton, 'Save'));

    expect(find.text('Changes saved'), findsOneWidget);
    expect(find.text('-Rs 250'), findsOneWidget);
    expect(find.textContaining('Ali'), findsOneWidget);
    final row = await db.transactionsDao.findById('t-1');
    expect((row!.amount, row.counterparty, row.version), (25000, 'Ali', 2));
    expect(await tester.runAsync(() => db.transactionsDao.tagsOf('t-1')), ['eid', 'family']);
  });

  testWidgets('delete from the edit screen, then undo', (tester) async {
    final db = await pumpApp(tester, savedLocale: 'en', signedIn: true);
    await insertAccount(db, 'cash', owner: me, opening: 100000);
    await tester.runAsync(
      () => insertTxn(
        db,
        type: TxnType.expense,
        account: 'cash',
        amount: 15000,
        profile: me,
        id: 't-1',
      ),
    );
    await openActivity(tester);
    await tester.tap(find.text('-Rs 150'));
    await settle(tester);
    await tester.tap(find.byTooltip('Delete entry'));
    await settle(tester);

    expect(find.text('Entry deleted'), findsOneWidget);
    expect(find.text('No entries yet'), findsOneWidget);
    expect((await tester.runAsync(() => db.accountsDao.balanceOf('cash')))!.minor, 100000);

    await tester.tap(find.text('Undo'));
    await settle(tester);
    expect(find.text('-Rs 150'), findsOneWidget);
    expect((await tester.runAsync(() => db.accountsDao.balanceOf('cash')))!.minor, 85000);
  });

  testWidgets('Urdu: right-to-left, translated transfer title', (tester) async {
    final db = await pumpApp(tester, savedLocale: 'ur', signedIn: true);
    await insertAccount(db, 'cash', owner: me);
    await insertAccount(db, 'bank', owner: me, type: AccountType.bank);
    await tester.runAsync(
      () => insertTxn(
        db,
        type: TxnType.transfer,
        account: 'bank',
        to: 'cash',
        amount: 100,
        profile: me,
      ),
    );
    await openActivity(tester, menu: 'مزید اختیارات', item: 'سرگرمی');
    expect(Directionality.of(tester.element(find.byType(ActivityScreen))), TextDirection.rtl);
    expect(find.text('Account bank سے Account cash'), findsOneWidget);
    await checkGuidelines(tester);
  });

  for (final locale in ['en', 'ur']) {
    testWidgets('activity ($locale) works at 200% text without overflow', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.625;
      addTearDown(tester.view.reset);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final db = await pumpApp(tester, savedLocale: locale, signedIn: true);
      await insertAccount(db, 'cash', owner: me);
      await tester.runAsync(
        () => insertTxn(db, type: TxnType.expense, account: 'cash', amount: 123456789, profile: me),
      );
      if (locale == 'en') {
        await openActivity(tester);
      } else {
        await openActivity(tester, menu: 'مزید اختیارات', item: 'سرگرمی');
      }
      expect(tester.takeException(), isNull);
    });
  }
}
