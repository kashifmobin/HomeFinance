import 'package:flutter_test/flutter_test.dart';
import 'package:home_ledger/core/launch/launch_actions.dart';
import 'package:home_ledger/features/settings/presentation/reminder_screen.dart';
import 'package:home_ledger/features/transactions/domain/entry_draft.dart';
import 'package:home_ledger/features/transactions/presentation/quick_add_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/db/ledger_fixtures.dart';
import '../../helpers/fake_api.dart';
import '../../helpers/fake_nudge.dart';
import '../../helpers/test_app.dart';

Future<void> openReminder(WidgetTester tester, {bool urdu = false}) async {
  await tester.tap(find.byTooltip(urdu ? 'مزید اختیارات' : 'More options'));
  await settle(tester);
  await tester.tap(find.text(urdu ? 'شام کی یاد دہانی' : 'Evening reminder'));
  await settle(tester);
  expect(find.byType(ReminderScreen), findsOneWidget);
}

void main() {
  testWidgets('turn on: asks permission, schedules 9 pm in the current language', (tester) async {
    final nudge = FakeNudgeScheduler();
    final db = await pumpApp(tester, savedLocale: 'en', signedIn: true, nudge: nudge);
    expect(nudge.scheduledMinutes, isNull);
    await openReminder(tester);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await tester.tap(find.byType(Switch));
    await settle(tester);
    expect(nudge.permissionRequests, 1);
    expect((await db.settingsDao.get()).nudgeMinutes, defaultNudgeMinutes);
    expect(nudge.scheduledMinutes, 21 * 60);
    expect(nudge.title, 'Any cash spending today?');

    await tester.tap(find.byType(Switch));
    await settle(tester);
    expect((await db.settingsDao.get()).nudgeMinutes, isNull);
    expect(nudge.scheduledMinutes, isNull);
  });

  testWidgets('permission refused: stays off with an explanation', (tester) async {
    final nudge = FakeNudgeScheduler(allow: false);
    final db = await pumpApp(tester, savedLocale: 'en', signedIn: true, nudge: nudge);
    await openReminder(tester);
    await tester.tap(find.byType(Switch));
    await settle(tester);
    expect(find.textContaining('Notifications are off for Home Ledger'), findsOneWidget);
    expect((await db.settingsDao.get()).nudgeMinutes, isNull);
  });

  testWidgets('Urdu text in the reminder; reschedules when the language changes', (tester) async {
    final nudge = FakeNudgeScheduler();
    final db = await pumpApp(tester, savedLocale: 'ur', signedIn: true, nudge: nudge);
    await db.settingsDao.setNudgeMinutes(20 * 60 + 30);
    await settle(tester);
    expect(nudge.scheduledMinutes, 20 * 60 + 30);
    expect(nudge.title, 'آج کوئی نقد خرچ ہوا؟');
    await db.settingsDao.setLocale('en');
    await settle(tester);
    expect(nudge.title, 'Any cash spending today?');
  });

  testWidgets('tapping the reminder opens quick add', (tester) async {
    final nudge = FakeNudgeScheduler();
    final db = await pumpApp(tester, savedLocale: 'en', signedIn: true, nudge: nudge);
    await insertAccount(db, 'cash', owner: ApiFixtures.profileId);
    nudge.onOpen!(LaunchAction.quickAddExpense);
    await settle(tester);
    expect(find.byType(QuickAddScreen), findsOneWidget);
  });

  testWidgets('launched by the reminder or an income shortcut', (tester) async {
    final nudge = FakeNudgeScheduler(launch: LaunchAction.quickAddIncome);
    final db = await pumpApp(tester, savedLocale: 'en', signedIn: true, nudge: nudge);
    await insertAccount(db, 'cash', owner: ApiFixtures.profileId);
    await settle(tester);
    final screen = tester.widget<QuickAddScreen>(find.byType(QuickAddScreen));
    expect(screen.initialType, EntryType.income);
  });

  testWidgets('signed out: the action waits for sign-in', (tester) async {
    final nudge = FakeNudgeScheduler(launch: LaunchAction.quickAddExpense);
    await pumpApp(tester, savedLocale: 'en', nudge: nudge);
    expect(find.byType(QuickAddScreen), findsNothing);
  });

  test('launch action ids round-trip', () {
    expect(LaunchAction.fromId('quick-add'), LaunchAction.quickAddExpense);
    expect(LaunchAction.fromId('nope'), isNull);
  });

  group('shortcuts, widget and tile (FAST-07)', () {
    testWidgets('shortcuts are set in the app language', (tester) async {
      final launch = FakeLaunchSources();
      final db = await pumpApp(tester, savedLocale: 'ur', signedIn: true, launch: launch);
      expect(launch.shortcuts, ('نقد خرچ لکھیں', 'عیدی لکھیں'));
      await db.settingsDao.setLocale('en');
      await settle(tester);
      expect(launch.shortcuts, ('Add cash expense', 'Add Eidi'));
    });

    testWidgets('"Add Eidi" shortcut opens quick add on income', (tester) async {
      final launch = FakeLaunchSources();
      final db = await pumpApp(tester, savedLocale: 'en', signedIn: true, launch: launch);
      await insertAccount(db, 'cash', owner: ApiFixtures.profileId);
      launch.onAction!(LaunchAction.quickAddIncome);
      await settle(tester);
      expect(
        tester.widget<QuickAddScreen>(find.byType(QuickAddScreen)).initialType,
        EntryType.income,
      );
      expect(find.text('Income'), findsOneWidget);
    });

    testWidgets('started from the widget or tile: quick add opens (2 taps to save)', (
      tester,
    ) async {
      final launch = FakeLaunchSources(initial: LaunchAction.quickAddExpense);
      final db = await pumpApp(tester, savedLocale: 'en', signedIn: true, launch: launch);
      await insertAccount(db, 'cash', owner: ApiFixtures.profileId);
      await settle(tester);
      expect(find.byType(QuickAddScreen), findsOneWidget);
    });
  });
}
