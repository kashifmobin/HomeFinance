import 'package:home_ledger/core/launch/launch_actions.dart';
import 'package:home_ledger/core/launch/launch_sources.dart';
import 'package:home_ledger/core/notifications/nudge_scheduler.dart';

/// Records what the app asks the reminder plugin to do (no real notifications in tests).
class FakeNudgeScheduler implements NudgeScheduler {
  FakeNudgeScheduler({this.allow = true, this.launch});

  bool allow;
  LaunchAction? launch;
  void Function(LaunchAction action)? onOpen;
  int? scheduledMinutes;
  String? title;
  String? body;
  int cancels = 0;
  int permissionRequests = 0;

  @override
  Future<void> init({required void Function(LaunchAction action) onOpen}) async =>
      this.onOpen = onOpen;

  @override
  Future<LaunchAction?> launchedBy() async => launch;

  @override
  Future<bool> requestPermission() async {
    permissionRequests++;
    return allow;
  }

  @override
  Future<void> scheduleDaily({
    required int minutesAfterMidnight,
    required String title,
    required String body,
    required String channelName,
  }) async {
    scheduledMinutes = minutesAfterMidnight;
    this.title = title;
    this.body = body;
  }

  @override
  Future<void> cancel() async {
    cancels++;
    scheduledMinutes = null;
  }
}

/// Stands in for app shortcuts and the widget/tile launch channel.
class FakeLaunchSources implements LaunchSources {
  FakeLaunchSources({this.initial});

  LaunchAction? initial;
  void Function(LaunchAction action)? onAction;
  (String, String)? shortcuts;

  @override
  Future<void> init({required void Function(LaunchAction action) onAction}) async =>
      this.onAction = onAction;

  @override
  Future<LaunchAction?> takeInitial() async {
    final a = initial;
    initial = null;
    return a;
  }

  @override
  Future<void> setShortcuts({required String addExpense, required String addEidi}) async =>
      shortcuts = (addExpense, addEidi);
}
