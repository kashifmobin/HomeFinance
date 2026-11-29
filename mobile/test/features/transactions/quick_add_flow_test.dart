import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:home_ledger/core/db/app_database.dart';
import 'package:home_ledger/core/db/tables/ledger_enums.dart';
import 'package:home_ledger/features/transactions/domain/entry_draft.dart';
import 'package:home_ledger/features/transactions/presentation/entry_screen.dart';
import 'package:home_ledger/features/transactions/presentation/quick_add_screen.dart';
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

Finder key(String label) => find.descendant(
  of: find.byType(QuickAddScreen),
  matching: find.widgetWithText(TextButton, label),
);

void main() {
  testWidgets('chai 150 in cash: + , 1 5 0, Save; 2 taps besides the digits, under 5 s', (
    tester,
  ) async {
    final db = await pumpApp(tester, savedLocale: 'en', signedIn: true);
    await insertAccount(db, 'cash', owner: me, opening: 100000);

    var taps = 0;
    Future<void> tap(Finder f) async {
      taps++;
      await tester.tap(f);
      await settle(tester);
    }

    await tap(find.text('Add entry'));
    expect(find.byType(QuickAddScreen), findsOneWidget);
    for (final d in ['1', '5', '0']) {
      await tap(key(d));
    }
    expect(find.text('Rs 150'), findsOneWidget);
    await tap(find.widgetWithText(FilledButton, 'Save'));

    expect(taps - 3, 2, reason: 'one tap to open, one to save');
    // A stopwatch here would time the test harness (and other tests running in parallel),
    // not a person. So the 5 s target (FAST-01) is checked from the taps at a deliberate
    // 0.8 s each; on-device timing is the Phase 5 integration test.
    const perTap = Duration(milliseconds: 800);
    expect(perTap * taps, lessThan(const Duration(seconds: 5)));
    expect(find.byType(QuickAddScreen), findsNothing);
    expect(find.text('Expense saved'), findsOneWidget);
    final row = (await db.select(db.transactions).get()).single;
    expect(
      (row.type, row.amount, row.accountId, row.method, row.categoryId),
      (TxnType.expense, 15000, 'cash', PayMethod.cash, null),
    );
  });

  testWidgets('starts from the last expense; Save is off until there is an amount', (tester) async {
    final db = await pumpApp(tester, savedLocale: 'en', signedIn: true);
    await insertAccount(db, 'cash', owner: me);
    await insertAccount(db, 'bank', owner: me, type: AccountType.bank);
    await tester.runAsync(
      () => insertTxn(
        db,
        type: TxnType.expense,
        account: 'bank',
        amount: 1,
        profile: me,
        category: '00000000-0000-4000-8000-000000000102',
      ),
    );
    await tester.tap(find.text('Add entry'));
    await settle(tester);
    expect(find.widgetWithText(ActionChip, 'Account bank'), findsOneWidget);
    expect(find.widgetWithText(ActionChip, 'Eating out'), findsOneWidget);
    expect(find.widgetWithText(ActionChip, 'Today'), findsOneWidget);
    expect(
      tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Save')).onPressed,
      isNull,
    );
    await checkGuidelines(tester);

    await tester.tap(key('0'));
    await settle(tester);
    expect(
      tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Save')).onPressed,
      isNull,
    );
  });

  testWidgets('More details carries the amount to the full form', (tester) async {
    final db = await pumpApp(tester, savedLocale: 'en', signedIn: true);
    await insertAccount(db, 'cash', owner: me);
    await tester.tap(find.text('Add entry'));
    await settle(tester);
    await tester.tap(key('2'));
    await tester.tap(key('00'));
    await settle(tester);
    await tester.tap(find.text('More details'));
    await settle(tester);
    expect(find.byType(EntryScreen), findsOneWidget);
    expect(find.text('200'), findsOneWidget);
  });

  testWidgets('income with a note', (tester) async {
    final db = await pumpApp(tester, savedLocale: 'en', signedIn: true);
    await insertAccount(db, 'cash', owner: me);
    await tester.tap(find.text('Add entry'));
    await settle(tester);
    await tester.tap(find.text('Income'));
    await settle(tester);
    await tester.tap(key('5'));
    await tester.tap(key('00'));
    await tester.ensureVisible(find.text('Add a note'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add a note'));
    await settle(tester);
    await tester.enterText(find.byType(TextField).last, 'Eidi from Nani');
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await settle(tester);
    final row = (await db.select(db.transactions).get()).single;
    expect((row.type, row.amount, row.note), (TxnType.income, 50000, 'Eidi from Nani'));
  });

  testWidgets('Urdu: right-to-left screen, keypad stays 1-2-3 left to right', (tester) async {
    final db = await pumpApp(tester, savedLocale: 'ur', signedIn: true);
    await insertAccount(db, 'cash', owner: me);
    await tester.tap(find.text('اندراج شامل کریں'));
    await settle(tester);
    expect(Directionality.of(tester.element(find.text('فوری اندراج'))), TextDirection.rtl);
    final one = tester.getCenter(key('1'));
    final three = tester.getCenter(key('3'));
    expect(one.dx, lessThan(three.dx));
    await checkGuidelines(tester);
    await tester.tap(key('1'));
    await tester.tap(key('5'));
    await tester.tap(key('0'));
    await settle(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'محفوظ کریں'));
    await settle(tester);
    expect((await db.select(db.transactions).getSingle()).amount, 15000);
  });

  for (final locale in ['en', 'ur']) {
    testWidgets('quick add ($locale) works at 200% text', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.625;
      addTearDown(tester.view.reset);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final db = await pumpApp(tester, savedLocale: locale, signedIn: true);
      await insertAccount(db, 'cash', owner: me);
      await tester.tap(find.text(locale == 'en' ? 'Add entry' : 'اندراج شامل کریں'));
      await settle(tester);
      expect(tester.takeException(), isNull);
      for (final d in ['9', '9', '9', '9', '9', '9', '9']) {
        await tester.tap(key(d));
      }
      await settle(tester);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('favourites: one tap saves a repeat entry for today, with undo', (tester) async {
    final db = await pumpApp(tester, savedLocale: 'en', signedIn: true);
    await insertAccount(db, 'cash', owner: me, opening: 100000);
    final today = DateTime.now();
    final on = DateTime(
      today.year,
      today.month,
      today.day,
    ).subtract(const Duration(days: 1)).toIso8601String().substring(0, 10);
    await tester.runAsync(() async {
      for (var i = 0; i < 2; i++) {
        final id = await insertTxn(
          db,
          type: TxnType.expense,
          account: 'cash',
          amount: 15000,
          profile: me,
          on: on,
        );
        await (db.update(
          db.transactions,
        )..where((t) => t.id.equals(id))).write(const TransactionsCompanion(note: Value('Chai')));
      }
    });

    var taps = 0;
    await tester.tap(find.text('Add entry'));
    taps++;
    await settle(tester);
    expect(find.text('Your usual'), findsOneWidget);
    await checkGuidelines(tester);
    await tester.ensureVisible(find.text('Chai Rs 150'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Chai Rs 150'));
    taps++;
    await settle(tester);

    expect(taps, 2);
    expect(find.text('Expense saved'), findsOneWidget);
    final rows = await db.select(db.transactions).get();
    expect(rows, hasLength(3));
    final saved = rows.firstWhere((r) => r.occurredOn != on);
    expect((saved.amount, saved.note, saved.accountId), (15000, 'Chai', 'cash'));

    await tester.tap(find.text('Undo'));
    await settle(tester);
    expect(await db.transactionsDao.findById(saved.id), isNull);
  });

  testWidgets('no favourites heading without history', (tester) async {
    final db = await pumpApp(tester, savedLocale: 'en', signedIn: true);
    await insertAccount(db, 'cash', owner: me);
    await tester.tap(find.text('Add entry'));
    await settle(tester);
    expect(find.text('Your usual'), findsNothing);
  });

  group('one-line entry (FAST-03)', () {
    Finder line() => find.widgetWithText(TextField, 'Type an entry');

    testWidgets('"grocery 4200 jazzcash" fills amount, category, method and account', (
      tester,
    ) async {
      final db = await pumpApp(tester, savedLocale: 'en', signedIn: true);
      await insertAccount(db, 'cash', owner: me);
      await insertAccount(
        db,
        'jc',
        owner: me,
        type: AccountType.wallet,
        createdAt: DateTime.utc(2026, 11, 21),
      );
      await tester.runAsync(
        () => db.accountsDao.updateAccount(
          'jc',
          const AccountsCompanion(name: Value('My JazzCash'), provider: Value('JazzCash')),
        ),
      );
      await tester.tap(find.text('Add entry'));
      await settle(tester);

      await tester.enterText(line(), 'grocery 4200 jazzcash');
      await settle(tester);
      expect(find.text('Rs 4,200'), findsOneWidget);
      expect(find.widgetWithText(ActionChip, 'Food & groceries'), findsOneWidget);
      expect(find.widgetWithText(ActionChip, 'My JazzCash'), findsOneWidget);

      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await settle(tester);
      final row = (await db.select(db.transactions).get()).single;
      expect(
        (row.amount, row.accountId, row.method, row.note),
        (420000, 'jc', PayMethod.jazzcash, 'grocery'),
      );
      expect(row.categoryId, '00000000-0000-4000-8000-000000000101');
    });

    testWidgets('"eidi Ali 1000" switches to income and keeps who gave', (tester) async {
      final db = await pumpApp(tester, savedLocale: 'en', signedIn: true);
      await insertAccount(db, 'cash', owner: me);
      await tester.tap(find.text('Add entry'));
      await settle(tester);
      await tester.enterText(line(), 'eidi Ali 1000');
      await settle(tester);
      final toggle = tester.widget<SegmentedButton<EntryType>>(
        find.byType(SegmentedButton<EntryType>),
      );
      expect(toggle.selected, {EntryType.income});
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await settle(tester);
      final row = (await db.select(db.transactions).get()).single;
      expect((row.type, row.amount, row.counterparty), (TxnType.income, 100000, 'Ali'));
    });

    testWidgets('Urdu line in the Urdu app', (tester) async {
      final db = await pumpApp(tester, savedLocale: 'ur', signedIn: true);
      await insertAccount(db, 'cash', owner: me);
      await tester.tap(find.text('اندراج شامل کریں'));
      await settle(tester);
      await tester.enterText(find.widgetWithText(TextField, 'اندراج لکھیں'), 'بجلی ۳۵۰۰');
      await settle(tester);
      await tester.tap(find.widgetWithText(FilledButton, 'محفوظ کریں'));
      await settle(tester);
      final row = (await db.select(db.transactions).get()).single;
      expect((row.amount, row.categoryId), (350000, '00000000-0000-4000-8000-000000000104'));
    });
  });
}
