import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:quick_actions/quick_actions.dart';

import 'launch_actions.dart';

/// Platform ways into the app (FAST-07), besides the reminder:
/// - app shortcuts on the launcher icon (quick_actions: Android and iOS);
/// - the Android home-screen widget and Quick Settings tile, which start MainActivity with an
///   action read over the `home_ledger/launch` channel.
/// iOS alternatives (WidgetKit widget, Control Center control) come with iPhone testing.
abstract class LaunchSources {
  Future<void> init({required void Function(LaunchAction action) onAction});

  /// The action the app was started with by the widget or tile, if any (taken once).
  Future<LaunchAction?> takeInitial();

  /// Long-press shortcuts, in the app language.
  Future<void> setShortcuts({required String addExpense, required String addEidi});
}

class PlatformLaunchSources implements LaunchSources {
  static const _channel = MethodChannel('home_ledger/launch');
  final _quickActions = const QuickActions();

  @override
  Future<void> init({required void Function(LaunchAction action) onAction}) async {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'action') {
        final action = LaunchAction.fromId(call.arguments as String?);
        if (action != null) onAction(action);
      }
    });
    await _quickActions.initialize((type) {
      final action = LaunchAction.fromId(type);
      if (action != null) onAction(action);
    });
  }

  @override
  Future<LaunchAction?> takeInitial() async {
    try {
      return LaunchAction.fromId(await _channel.invokeMethod<String>('takeInitialAction'));
    } on MissingPluginException {
      return null; // iOS until its widget exists
    }
  }

  @override
  Future<void> setShortcuts({required String addExpense, required String addEidi}) =>
      _quickActions.setShortcutItems([
        ShortcutItem(
          type: LaunchAction.quickAddExpense.id,
          localizedTitle: addExpense,
          icon: 'ic_quick_add',
        ),
        ShortcutItem(
          type: LaunchAction.quickAddIncome.id,
          localizedTitle: addEidi,
          icon: 'ic_quick_add',
        ),
      ]);
}

final launchSourcesProvider = Provider<LaunchSources>((ref) => PlatformLaunchSources());
