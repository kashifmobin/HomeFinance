import 'package:flutter_test/flutter_test.dart';
import 'package:home_ledger/core/db/tables/ledger_enums.dart';
import 'package:home_ledger/features/accounts/presentation/account_form_screen.dart';
import 'package:home_ledger/features/accounts/presentation/accounts_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/db/ledger_fixtures.dart';
import '../../helpers/fake_api.dart';
import '../../helpers/test_app.dart';

Future<void> openAccounts(
  WidgetTester tester, {
  String menu = 'More options',
  String item = 'Accounts',
}) async {
  await tester.tap(find.byTooltip(menu));
  await settle(tester);
  await tester.tap(find.text(item));
  await settle(tester);
  expect(find.byType(AccountsScreen), findsOneWidget);
}

Finder field(String label) => find.widgetWithText(TextField, label);

Future<void> checkGuidelines(WidgetTester tester) async {
  await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
  await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
  await expectLater(tester, meetsGuideline(textContrastGuideline));
}

Future<void> tapSave(WidgetTester tester, String label) async {
  final save = find.widgetWithText(FilledButton, label);
  await tester.scrollUntilVisible(
    save,
    100,
    scrollable: find
        .descendant(of: find.byType(AccountFormScreen), matching: find.byType(Scrollable))
        .first,
  );
  await tester.tap(save);
  await settle(tester);
}

void main() {
  testWidgets('empty list shows one action; adding cash shows its balance and the total', (
    tester,
  ) async {
    final db = await pumpApp(tester, savedLocale: 'en', signedIn: true);
    await openAccounts(tester);
    expect(find.text('Add where your money is'), findsOneWidget);
    await checkGuidelines(tester);

    await tester.tap(find.widgetWithText(FilledButton, 'Add account'));
    await settle(tester);
    expect(find.byType(AccountFormScreen), findsOneWidget);
    // The name starts as the kind.
    expect(find.descendant(of: field('Name'), matching: find.text('Cash')), findsOneWidget);
    await checkGuidelines(tester);

    await tester.enterText(field('Balance now'), '1,500');
    await tapSave(tester, 'Save account');

    expect(find.byType(AccountsScreen), findsOneWidget);
    expect(find.text('Account saved'), findsOneWidget);
    expect(find.text('Rs 1,500'), findsNWidgets(2)); // the account and the total
    final row = (await db.select(db.accounts).get()).single;
    expect(row.openingBalance, 150000);
    expect(row.type, AccountType.cash);
  });

  testWidgets('balances update live and the total adds up accounts', (tester) async {
    final db = await pumpApp(tester, savedLocale: 'en', signedIn: true);
    await insertAccount(db, 'bank', owner: ApiFixtures.profileId, opening: 1000000);
    await insertAccount(
      db,
      'card',
      owner: ApiFixtures.profileId,
      type: AccountType.card,
      last4: '4321',
    );
    await openAccounts(tester);
    expect(find.text('Rs 10,000'), findsNWidgets(2));
    expect(find.textContaining('4321'), findsOneWidget);

    await tester.runAsync(
      () => insertTxn(
        db,
        type: TxnType.expense,
        account: 'card',
        amount: 250000,
        profile: ApiFixtures.profileId,
      ),
    );
    await settle(tester);
    expect(find.text('-Rs 2,500'), findsOneWidget);
    expect(find.text('Rs 7,500'), findsOneWidget); // total
    await checkGuidelines(tester);
  });

  testWidgets('JazzCash: picking the kind names the account; edit renames it', (tester) async {
    final db = await pumpApp(tester, savedLocale: 'en', signedIn: true);
    await openAccounts(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Add account'));
    await settle(tester);

    await tester.tap(find.widgetWithText(ChoiceChip, 'JazzCash'));
    await settle(tester);
    expect(find.descendant(of: field('Name'), matching: find.text('JazzCash')), findsOneWidget);
    expect(field('Last 4 digits (optional)'), findsNothing);
    await tapSave(tester, 'Save account');

    final row = (await db.select(db.accounts).get()).single;
    expect((row.type, row.provider), (AccountType.wallet, 'JazzCash'));

    await tester.tap(find.text('JazzCash').last);
    await settle(tester);
    expect(find.text('Edit account'), findsOneWidget);
    await tester.enterText(field('Name'), 'My JazzCash');
    await tapSave(tester, 'Save account');
    expect(find.text('My JazzCash'), findsOneWidget);
    expect((await db.select(db.accounts).getSingle()).version, 2);
  });

  testWidgets('invalid input shows errors and saves nothing', (tester) async {
    final db = await pumpApp(tester, savedLocale: 'en', signedIn: true);
    await openAccounts(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Add account'));
    await settle(tester);
    await tester.tap(find.widgetWithText(ChoiceChip, 'Card'));
    await settle(tester);
    await tester.enterText(field('Name'), ' ');
    await tester.enterText(field('Last 4 digits (optional)'), '12');
    await tester.enterText(field('Balance now'), '12abc');
    await tapSave(tester, 'Save account');

    expect(find.text('Enter a name'), findsOneWidget);
    expect(find.text('Enter exactly 4 digits'), findsOneWidget);
    expect(find.text('Enter an amount like 1,500 or 1500.50'), findsOneWidget);
    expect(await db.select(db.accounts).get(), isEmpty);
  });

  testWidgets('with transactions, the opening balance is locked', (tester) async {
    final db = await pumpApp(tester, savedLocale: 'en', signedIn: true);
    await insertAccount(db, 'cash', owner: ApiFixtures.profileId, opening: 5000);
    await tester.runAsync(
      () => insertTxn(
        db,
        type: TxnType.expense,
        account: 'cash',
        amount: 100,
        profile: ApiFixtures.profileId,
      ),
    );
    await openAccounts(tester);
    await tester.tap(find.text('Account cash'));
    await settle(tester);
    expect(tester.widget<TextField>(field('Balance now')).enabled, isFalse);
    expect(find.textContaining('starting balance and currency are fixed'), findsOneWidget);
  });

  testWidgets('Urdu: right-to-left, translated kinds, gullak', (tester) async {
    final db = await pumpApp(tester, savedLocale: 'ur', signedIn: true);
    await insertAccount(
      db,
      'g',
      owner: ApiFixtures.profileId,
      type: AccountType.gullak,
      opening: 50000,
    );
    await openAccounts(tester, menu: 'مزید اختیارات', item: 'اکاؤنٹس');
    expect(Directionality.of(tester.element(find.byType(AccountsScreen))), TextDirection.rtl);
    expect(find.textContaining('گلک'), findsWidgets);
    await checkGuidelines(tester);

    await tester.tap(find.byType(FloatingActionButton));
    await settle(tester);
    expect(find.widgetWithText(ChoiceChip, 'گلک'), findsOneWidget);
    await checkGuidelines(tester);
  });

  for (final locale in ['en', 'ur']) {
    testWidgets('accounts ($locale) work at 200% text without overflow', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.625;
      addTearDown(tester.view.reset);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      final db = await pumpApp(tester, savedLocale: locale, signedIn: true);
      await insertAccount(
        db,
        'bank',
        owner: ApiFixtures.profileId,
        type: AccountType.bank,
        last4: '1234',
        opening: 123456789,
      );
      if (locale == 'en') {
        await openAccounts(tester);
      } else {
        await openAccounts(tester, menu: 'مزید اختیارات', item: 'اکاؤنٹس');
      }
      expect(tester.takeException(), isNull);
      await tester.tap(find.byType(FloatingActionButton));
      await settle(tester);
      expect(tester.takeException(), isNull);
    });
  }
}
