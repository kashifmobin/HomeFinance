import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/db/db_providers.dart';
import '../core/launch/launch_actions.dart';
import '../core/launch/launch_sources.dart';
import '../core/notifications/nudge_scheduler.dart';
import '../l10n/app_localizations.dart';
import 'router.dart';

/// Connects the outside ways in (reminder, shortcuts, widget, tile) to the app:
/// - sets the app-icon shortcuts in the current language;
/// - keeps the evening reminder scheduled to match the settings, in the current language;
/// - opens quick add for a pending launch action once someone is signed in.
/// The app lock (above this) still covers the screen until it is unlocked.
class LaunchActionHandler extends ConsumerStatefulWidget {
  const LaunchActionHandler({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<LaunchActionHandler> createState() => _LaunchActionHandlerState();
}

class _LaunchActionHandlerState extends ConsumerState<LaunchActionHandler> {
  (int?, String)? _scheduled; // (minutes, language) last applied
  String? _shortcutsLanguage;

  @override
  void initState() {
    super.initState();
    unawaited(_start());
  }

  Future<void> _start() async {
    final scheduler = ref.read(nudgeSchedulerProvider);
    final pending = ref.read(pendingLaunchActionProvider.notifier);
    try {
      await scheduler.init(onOpen: pending.request);
      final launched = await scheduler.launchedBy();
      if (launched != null) pending.request(launched);
    } on Object catch (e) {
      debugPrint('Reminder setup failed: $e'); // never blocks the app
    }
    try {
      final sources = ref.read(launchSourcesProvider);
      await sources.init(onAction: pending.request);
      final initial = await sources.takeInitial();
      if (initial != null) pending.request(initial);
    } on Object catch (e) {
      debugPrint('Shortcut setup failed: $e');
    }
  }

  void _syncShortcuts(AppLocalizations l10n, String language) {
    if (_shortcutsLanguage == language) return;
    _shortcutsLanguage = language;
    unawaited(
      ref
          .read(launchSourcesProvider)
          .setShortcuts(addExpense: l10n.shortcutAddExpense, addEidi: l10n.shortcutAddEidi)
          .catchError((Object e) => debugPrint('Shortcuts failed: $e')),
    );
  }

  void _syncReminder(int? minutes, AppLocalizations l10n, String language) {
    if (_scheduled == (minutes, language)) return;
    _scheduled = (minutes, language);
    final scheduler = ref.read(nudgeSchedulerProvider);
    unawaited(
      (minutes == null
              ? scheduler.cancel()
              : scheduler.scheduleDaily(
                  minutesAfterMidnight: minutes,
                  title: l10n.nudgeTitle,
                  body: l10n.nudgeBody,
                  channelName: l10n.nudgeChannel,
                ))
          .catchError((Object e) => debugPrint('Reminder schedule failed: $e')),
    );
  }

  void _open(LaunchAction action) {
    final signedIn = ref.read(appSettingsProvider).value?.currentProfileId != null;
    if (!signedIn) return; // kept pending until sign-in
    ref.read(pendingLaunchActionProvider.notifier).clear();
    final router = ref.read(routerProvider);
    router.push(switch (action) {
      LaunchAction.quickAddExpense => AppRoutes.quickAdd,
      LaunchAction.quickAddIncome => AppRoutes.quickAddIncome,
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final language = Localizations.localeOf(context).languageCode;
    final settings = ref.watch(appSettingsProvider).value;
    if (settings != null) _syncReminder(settings.nudgeMinutes, l10n, language);
    _syncShortcuts(l10n, language);

    final pending = ref.watch(pendingLaunchActionProvider);
    if (pending != null && settings?.currentProfileId != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && ref.read(pendingLaunchActionProvider) == pending) _open(pending);
      });
    }
    return widget.child;
  }
}
