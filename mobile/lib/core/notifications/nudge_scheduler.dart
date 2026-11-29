import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../launch/launch_actions.dart';

/// The daily evening reminder (FAST-06): a local notification only, nothing leaves the
/// phone. Abstract so widget tests use a fake.
abstract class NudgeScheduler {
  /// Prepares the plugin; [onOpen] runs when the person taps the reminder.
  Future<void> init({required void Function(LaunchAction action) onOpen});

  /// The action of the reminder that launched the app, if it was launched by one.
  Future<LaunchAction?> launchedBy();

  /// Asks for permission to show notifications (Android 13+, iOS). False if refused.
  Future<bool> requestPermission();

  /// Shows [title]/[body] every day at [minutesAfterMidnight] local time, replacing any
  /// earlier schedule.
  Future<void> scheduleDaily({
    required int minutesAfterMidnight,
    required String title,
    required String body,
    required String channelName,
  });

  Future<void> cancel();
}

/// [NudgeScheduler] on flutter_local_notifications (Android, iOS). Scheduling is inexact
/// (no exact-alarm permission): the reminder may come a few minutes late, which is fine.
class LocalNudgeScheduler implements NudgeScheduler {
  LocalNudgeScheduler([FlutterLocalNotificationsPlugin? plugin])
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  static const _id = 1;
  static const _channelId = 'evening_nudge';
  bool _ready = false;

  @override
  Future<void> init({required void Function(LaunchAction action) onOpen}) async {
    if (_ready) return;
    tzdata.initializeTimeZones();
    try {
      final local = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(local.identifier));
    } on Object catch (e) {
      // Unknown zone name: fall back to Pakistan time, the app's home market.
      debugPrint('Time zone not found ($e); using Asia/Karachi');
      tz.setLocalLocation(tz.getLocation('Asia/Karachi'));
    }
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
      onDidReceiveNotificationResponse: (r) {
        final action = LaunchAction.fromId(r.payload);
        if (action != null) onOpen(action);
      },
    );
    _ready = true;
  }

  @override
  Future<LaunchAction?> launchedBy() async {
    final details = await _plugin.getNotificationAppLaunchDetails();
    if (details == null || !details.didNotificationLaunchApp) return null;
    return LaunchAction.fromId(details.notificationResponse?.payload);
  }

  @override
  Future<bool> requestPermission() async {
    final android = _plugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    if (android != null) return await android.requestNotificationsPermission() ?? false;
    final ios = _plugin.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>();
    if (ios != null) return await ios.requestPermissions(alert: true, sound: true) ?? false;
    return false;
  }

  @override
  Future<void> scheduleDaily({
    required int minutesAfterMidnight,
    required String title,
    required String body,
    required String channelName,
  }) async {
    await _plugin.cancel(id: _id);
    final now = tz.TZDateTime.now(tz.local);
    var at = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      minutesAfterMidnight ~/ 60,
      minutesAfterMidnight % 60,
    );
    if (!at.isAfter(now)) at = at.add(const Duration(days: 1));
    await _plugin.zonedSchedule(
      id: _id,
      scheduledDate: at,
      title: title,
      body: body,
      payload: LaunchAction.quickAddExpense.id,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          channelName,
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
        ),
        iOS: const DarwinNotificationDetails(),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  @override
  Future<void> cancel() => _plugin.cancel(id: _id);
}

final nudgeSchedulerProvider = Provider<NudgeScheduler>((ref) => LocalNudgeScheduler());
