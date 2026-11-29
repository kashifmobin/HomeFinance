import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:home_ledger/core/db/app_database.dart';
import 'package:home_ledger/core/db/tables/ledger_enums.dart';
import 'package:home_ledger/features/accounts/presentation/account_form_screen.dart';
import 'package:home_ledger/features/transactions/presentation/entry_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/db/ledger_fixtures.dart';
import '../../helpers/fake_api.dart';
import '../../helpers/test_app.dart';

Future<void> checkGuidelines(WidgetTester tester) async {
  await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
  await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
  await expectLater(tester, meetsGuideline(textContrastGuideline));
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

/// Picks an option in the open bottom sheet, scrolling it if needed.
Future<void> pickInSheet(WidgetTester tester, String label) async {
  final sheet = find.descendant(of: find.byType(BottomSheet), matching: find.byType(Scrollable));
  final option = find.descendant(of: find.byType(BottomSheet), matching: find.text(label));
  await tester.scrollUntilVisible(option, 100, scrollable: sheet.first);
  await tester.tap(option);
  await settle(tester);
}

/// "Add entry" opens quick add; the full form is behind "More details".
Future<void> openEntry(WidgetTester tester, String button) async {
  await tester.tap(find.text(button));
  await settle(tester);
  final more = find.text(button == 'Add entry' ? 'More details' : 'مزید تفصیل');
  if (more.evaluate().isNotEmpty) {
    await tester.tap(more);
    await settle(tester);
    expect(find.byType(EntryScreen), findsOneWidget);
  }
}

void main() {
  const me = ApiFixtures.profileId;

  testWidgets('no accounts: the form asks for one first', (tester) async {
    await pumpApp(tester, savedLocale: 'en', signedIn: true);
    await openEntry(tester, 'Add entry');
    expect(find.text('Add an account first'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Add account'));
    await settle(tester);
    expect(find.byType(AccountFormScreen), findsOneWidget);
  });

  testWidgets('amount and Save: an expense in two steps, with undo', (tester) async {
    final db = await pumpApp(tester, savedLocale: 'en', signedIn: true);
    await insertAccount(db, 'jc', owner: me, type: AccountType.wallet, opening: 100000);
    await tester.runAsync(
      () =>
          db.accountsDao.updateAccount('jc', const AccountsCompanion(provider: Value('JazzCash'))),
    );
    await openEntry(tester, 'Add entry');
    await checkGuidelines(tester);

    // The amount field is focused and the method follows the account.
    expect(tester.widget<TextField>(find.byType(TextField).first).autofocus, isTrue);
    expect(find.text('JazzCash'), findsWidgets);
    await tester.enterText(find.byType(TextField).first, '150');
    await tapInForm(tester, find.widgetWithText(FilledButton, 'Save'));

    expect(find.byType(EntryScreen), findsNothing);
    expect(find.text('Expense saved'), findsOneWidget);
    final row = (await db.select(db.transactions).get()).single;
    expect(
      (row.type, row.amount, row.method, row.categoryId),
      (TxnType.expense, 15000, PayMethod.jazzcash, null),
    );

    await tester.tap(find.text('Undo'));
    await settle(tester);
    expect((await db.select(db.transactions).getSingle()).deletedAt, isNotNull);
  });

  testWidgets('category sets the purpose; charity is "given"', (tester) async {
    final db = await pumpApp(tester, savedLocale: 'en', signedIn: true);
    await insertAccount(db, 'cash', owner: me, opening: 100000);
    await openEntry(tester, 'Add entry');
    await tester.enterText(find.byType(TextField).first, '500');

    await tapInForm(tester, find.text('Uncategorized'));
    await pickInSheet(tester, 'Charity, Sadaqah & Zakat');
    final purpose = tester.widget<SegmentedButton<PurposeType>>(
      find.byType(SegmentedButton<PurposeType>),
    );
    expect(purpose.selected, {PurposeType.give});

    await tester.enterText(find.widgetWithText(TextField, 'Note: what was it for?'), 'masjid');
    await tapInForm(tester, find.widgetWithText(FilledButton, 'Save'));
    final row = (await db.select(db.transactions).get()).single;
    expect(row.purpose, PurposeType.give);
    expect(row.note, 'masjid');
    expect(row.categoryId, '00000000-0000-4000-8000-000000000112');
  });

  testWidgets('income: income categories, no purpose, balance goes up', (tester) async {
    final db = await pumpApp(tester, savedLocale: 'en', signedIn: true);
    await insertAccount(db, 'bank', owner: me, type: AccountType.bank);
    await openEntry(tester, 'Add entry');
    await tester.tap(find.text('Income'));
    await settle(tester);
    expect(find.byType(SegmentedButton<PurposeType>), findsNothing);
    expect(find.text('Bank transfer'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, '80,000');
    await tapInForm(tester, find.text('Uncategorized'));
    expect(find.text('Charity, Sadaqah & Zakat'), findsNothing);
    await pickInSheet(tester, 'Salary');
    await tapInForm(tester, find.widgetWithText(FilledButton, 'Save'));
    expect(find.text('Income saved'), findsOneWidget);
    expect((await tester.runAsync(() => db.accountsDao.balanceOf('bank')))!.minor, 8000000);
  });

  testWidgets('a bad amount shows an error and saves nothing', (tester) async {
    final db = await pumpApp(tester, savedLocale: 'en', signedIn: true);
    await insertAccount(db, 'cash', owner: me);
    await openEntry(tester, 'Add entry');
    await tapInForm(tester, find.widgetWithText(FilledButton, 'Save'));
    await tester.drag(_form, const Offset(0, 2000)); // back to the amount
    await settle(tester);
    expect(find.text('Enter an amount'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, '0');
    await tapInForm(tester, find.widgetWithText(FilledButton, 'Save'));
    await tester.drag(_form, const Offset(0, 2000));
    await settle(tester);
    expect(find.text('Enter an amount above zero'), findsOneWidget);
    expect(await db.select(db.transactions).get(), isEmpty);
  });

  testWidgets('Urdu: right-to-left and translated, saves with Urdu digits', (tester) async {
    final db = await pumpApp(tester, savedLocale: 'ur', signedIn: true);
    await insertAccount(db, 'cash', owner: me, opening: 100000);
    await openEntry(tester, 'اندراج شامل کریں');
    expect(Directionality.of(tester.element(find.byType(EntryScreen))), TextDirection.rtl);
    expect(find.text('بغیر زمرہ'), findsOneWidget);
    await checkGuidelines(tester);
    await tester.enterText(find.byType(TextField).first, '۱۵۰');
    await tapInForm(tester, find.widgetWithText(FilledButton, 'محفوظ کریں'));
    expect(find.text('خرچ محفوظ ہو گیا'), findsOneWidget);
    expect((await db.select(db.transactions).getSingle()).amount, 15000);
  });

  testWidgets('transfer: from and to accounts, no category or method', (tester) async {
    final db = await pumpApp(tester, savedLocale: 'en', signedIn: true);
    await insertAccount(db, 'bank', owner: me, type: AccountType.bank, opening: 1000000);
    await insertAccount(db, 'cash', owner: me, createdAt: DateTime.utc(2026, 11, 21));
    await openEntry(tester, 'Add entry');
    await tester.tap(find.text('Transfer'));
    await settle(tester);
    expect(find.text('From account'), findsOneWidget);
    expect(find.text('To account'), findsOneWidget);
    expect(find.text('Category'), findsNothing);
    expect(find.text('Payment method'), findsNothing);
    expect(find.byType(SegmentedButton<PurposeType>), findsNothing);
    await checkGuidelines(tester);

    await tester.enterText(find.byType(TextField).first, '5,000');
    await tapInForm(tester, find.widgetWithText(FilledButton, 'Save'));
    expect(find.text('Transfer saved'), findsOneWidget);
    final row = (await db.select(db.transactions).get()).single;
    expect(
      (row.type, row.accountId, row.toAccountId, row.amount),
      (TxnType.transfer, 'bank', 'cash', 500000),
    );
  });

  testWidgets('transfer with one account asks for a second', (tester) async {
    final db = await pumpApp(tester, savedLocale: 'en', signedIn: true);
    await insertAccount(db, 'cash', owner: me);
    await openEntry(tester, 'Add entry');
    await tester.tap(find.text('Transfer'));
    await settle(tester);
    await tester.enterText(find.byType(TextField).first, '100');
    await tapInForm(tester, find.widgetWithText(FilledButton, 'Save'));
    await tester.drag(_form, const Offset(0, 2000));
    await settle(tester);
    expect(find.text('Add a second account to move money between them.'), findsOneWidget);
    expect(await db.select(db.transactions).get(), isEmpty);
  });

  testWidgets('transfer in Urdu', (tester) async {
    final db = await pumpApp(tester, savedLocale: 'ur', signedIn: true);
    await insertAccount(db, 'a', owner: me);
    await insertAccount(db, 'b', owner: me, createdAt: DateTime.utc(2026, 11, 21));
    await openEntry(tester, 'اندراج شامل کریں');
    await tester.tap(find.text('منتقلی'));
    await settle(tester);
    expect(find.text('کس اکاؤنٹ سے'), findsOneWidget);
    expect(find.text('کس اکاؤنٹ میں'), findsOneWidget);
    await checkGuidelines(tester);
  });

  for (final locale in ['en', 'ur']) {
    testWidgets('entry form ($locale) works at 200% text without overflow', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.625;
      addTearDown(tester.view.reset);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final db = await pumpApp(tester, savedLocale: locale, signedIn: true);
      await insertAccount(db, 'cash', owner: me);
      await openEntry(tester, locale == 'en' ? 'Add entry' : 'اندراج شامل کریں');
      expect(tester.takeException(), isNull);
      await tester.scrollUntilVisible(find.byType(FilledButton), 100, scrollable: _form);
      expect(tester.takeException(), isNull);
    });
  }
}
