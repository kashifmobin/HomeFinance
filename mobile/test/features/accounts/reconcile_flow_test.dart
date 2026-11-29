import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:home_ledger/core/db/app_database.dart';
import 'package:home_ledger/core/db/tables/ledger_enums.dart';
import 'package:home_ledger/features/accounts/presentation/accounts_screen.dart';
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

Future<void> openAccounts(WidgetTester tester, {bool urdu = false}) async {
  await tester.tap(find.byTooltip(urdu ? 'مزید اختیارات' : 'More options'));
  await settle(tester);
  await tester.tap(find.text(urdu ? 'اکاؤنٹس' : 'Accounts'));
  await settle(tester);
  expect(find.byType(AccountsScreen), findsOneWidget);
}

String isoDay(DateTime d) => d.toIso8601String().substring(0, 10);

void main() {
  final weekAgo = DateTime.now().toUtc().subtract(const Duration(days: 8));

  testWidgets('"Still right?" for an account not checked in 7 days; Yes hides it', (tester) async {
    final db = await pumpApp(tester, savedLocale: 'en', signedIn: true);
    await insertAccount(db, 'cash', owner: me, opening: 1240000, createdAt: weekAgo);
    await openAccounts(tester);
    expect(find.text('Is this still right?'), findsOneWidget);
    expect(find.text('Your Account cash in the app is Rs 12,400.'), findsOneWidget);
    await checkGuidelines(tester);

    await tester.tap(find.text("Yes, it's right"));
    await settle(tester);
    expect(find.text('Balance confirmed'), findsOneWidget);
    expect(find.text('Is this still right?'), findsNothing);
    expect(await db.select(db.transactions).get(), isEmpty);
    expect((await db.accountsDao.findById('cash'))!.reconciledAt, isNotNull);
  });

  testWidgets('No, fix it: the real amount adds one adjustment', (tester) async {
    final db = await pumpApp(tester, savedLocale: 'en', signedIn: true);
    await insertAccount(db, 'cash', owner: me, opening: 1240000, createdAt: weekAgo);
    await openAccounts(tester);
    await tester.tap(find.text('No, fix it'));
    await settle(tester);
    expect(find.text('In the app: Rs 12,400'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextField, 'Actual balance now'), '11,900');
    await tester.tap(find.text('Save balance'));
    await settle(tester);

    expect(find.text('Balance adjusted by -Rs 500'), findsOneWidget);
    expect(find.text('Rs 11,900'), findsNWidgets(2)); // account and total
    final adj = (await db.select(db.transactions).get()).single;
    expect((adj.type, adj.amount), (TxnType.adjustment, -50000));
  });

  testWidgets('a new account is not asked about', (tester) async {
    final db = await pumpApp(tester, savedLocale: 'en', signedIn: true);
    await insertAccount(db, 'cash', owner: me, createdAt: DateTime.now().toUtc());
    await openAccounts(tester);
    expect(find.text('Is this still right?'), findsNothing);
  });

  testWidgets('Urdu reminder card', (tester) async {
    final db = await pumpApp(tester, savedLocale: 'ur', signedIn: true);
    await insertAccount(db, 'cash', owner: me, opening: 100000, createdAt: weekAgo);
    await openAccounts(tester, urdu: true);
    expect(find.text('کیا یہ اب بھی درست ہے؟'), findsOneWidget);
    await checkGuidelines(tester);
  });

  testWidgets('adjustments show as "Balance adjustment" and only offer delete', (tester) async {
    final db = await pumpApp(tester, savedLocale: 'en', signedIn: true);
    await insertAccount(db, 'cash', owner: me, opening: 100000);
    await tester.runAsync(
      () => insertTxn(
        db,
        id: 'adj',
        type: TxnType.adjustment,
        account: 'cash',
        amount: -5000,
        profile: me,
      ),
    );
    await tester.tap(find.byTooltip('More options'));
    await settle(tester);
    await tester.tap(find.text('Activity'));
    await settle(tester);
    expect(find.text('Balance adjustment'), findsOneWidget);
    expect(find.text('-Rs 50'), findsOneWidget);

    await tester.tap(find.text('Balance adjustment'));
    await settle(tester);
    await tester.tap(find.text('Delete this adjustment'));
    await settle(tester);
    expect(find.text('Entry deleted'), findsOneWidget);
    expect((await tester.runAsync(() => db.accountsDao.balanceOf('cash')))!.minor, 100000);
  });

  testWidgets('same as yesterday: all ticked, untick one, add the rest with one undo', (
    tester,
  ) async {
    final db = await pumpApp(tester, savedLocale: 'en', signedIn: true);
    await insertAccount(db, 'cash', owner: me, opening: 1000000);
    final now = DateTime.now();
    final yesterday = isoDay(DateTime(now.year, now.month, now.day - 1));
    await tester.runAsync(() async {
      for (final (note, amount) in [('Chai', 15000), ('Rickshaw', 30000), ('Lunch', 50000)]) {
        final id = await insertTxn(
          db,
          type: TxnType.expense,
          account: 'cash',
          amount: amount,
          profile: me,
          on: yesterday,
        );
        await (db.update(
          db.transactions,
        )..where((t) => t.id.equals(id))).write(TransactionsCompanion(note: Value(note)));
      }
    });

    await tester.tap(find.text('Add entry'));
    await settle(tester);
    expect(find.byType(QuickAddScreen), findsOneWidget);
    await tester.tap(find.text('Same as yesterday'));
    await settle(tester);
    expect(find.text('Add 3 entries'), findsOneWidget);
    await checkGuidelines(tester);

    await tester.tap(find.widgetWithText(CheckboxListTile, 'Lunch'));
    await settle(tester);
    await tester.tap(find.text('Add 2 entries'));
    await settle(tester);

    expect(find.text('2 entries added'), findsOneWidget);
    final today = isoDay(DateTime(now.year, now.month, now.day));
    final added = (await db.select(db.transactions).get())
        .where((t) => t.occurredOn == today)
        .toList();
    expect({for (final t in added) t.note}, {'Chai', 'Rickshaw'});

    await tester.tap(find.text('Undo'));
    await settle(tester);
    final live = await db.transactionsDao.entriesOn(me, today, TxnType.expense);
    expect(live, isEmpty);
  });
}
