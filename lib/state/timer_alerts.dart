import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timezone/timezone.dart' as tz;

import 'local_notifications.dart';

/// Puts up a system notification when a cooking-mode timer ends, so it is
/// heard with the app in the background or the screen locked.
abstract class TimerAlerts {
  /// Asks for permission to post notifications (Android 13+). Call it from
  /// a user action, such as starting a timer.
  Future<void> requestPermission();

  /// Schedules notification [id] for [at], replacing one with the same id.
  Future<void> schedule(int id, DateTime at, String title, String body);

  /// Cancels notification [id], scheduled or already showing.
  Future<void> cancel(int id);

  /// Starts a timer of [length] in the phone's Clock app, named [label],
  /// without leaving this app. Returns false if no Clock app took it.
  Future<bool> startClockTimer(Duration length, String label);
}

final timerAlertsProvider = Provider<TimerAlerts>(
  (ref) => defaultTargetPlatform == TargetPlatform.android && !kIsWeb
      ? LocalTimerAlerts()
      : const NoTimerAlerts(),
);

class NoTimerAlerts implements TimerAlerts {
  const NoTimerAlerts();
  @override
  Future<void> requestPermission() async {}
  @override
  Future<void> schedule(int id, DateTime at, String title, String body) async {}
  @override
  Future<void> cancel(int id) async {}
  @override
  Future<bool> startClockTimer(Duration length, String label) async => false;
}

class LocalTimerAlerts implements TimerAlerts {
  static const _clock = MethodChannel('crumb_trail/clock');
  final _local = LocalNotifications.instance;
  bool _asked = false;

  static final _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'cook_timers',
      'Cooking timers',
      channelDescription: 'Rings when a cooking-mode timer is up',
      importance: Importance.max,
      priority: Priority.max,
      category: AndroidNotificationCategory.alarm,
      audioAttributesUsage: AudioAttributesUsage.alarm,
      visibility: NotificationVisibility.public,
      // Keep ringing until the notification is opened or swiped away.
      additionalFlags: Int32List.fromList([4]), // FLAG_INSISTENT
    ),
  );

  @override
  Future<void> requestPermission() async {
    if (_asked) return;
    _asked = true;
    try {
      if (!await _local.init()) return;
      await _local.android?.requestNotificationsPermission();
    } catch (e) {
      debugPrint('Timer notifications unavailable: $e');
    }
  }

  @override
  Future<void> schedule(int id, DateTime at, String title, String body) async {
    try {
      if (!await _local.init()) return;
      await _local.plugin.zonedSchedule(
        id: id,
        scheduledDate: tz.TZDateTime.from(at.toUtc(), tz.UTC),
        notificationDetails: _details,
        androidScheduleMode: await _local.scheduleMode(),
        title: title,
        body: body,
      );
    } catch (e) {
      debugPrint('Could not schedule timer notification: $e');
    }
  }

  @override
  Future<void> cancel(int id) async {
    try {
      if (!await _local.init()) return;
      await _local.plugin.cancel(id: id);
    } catch (e) {
      debugPrint('Could not cancel timer notification: $e');
    }
  }

  @override
  Future<bool> startClockTimer(Duration length, String label) async {
    try {
      return await _clock.invokeMethod<bool>('setTimer', {
            'seconds': length.inSeconds,
            'message': label,
          }) ??
          false;
    } catch (e) {
      debugPrint('Could not start Clock timer: $e');
      return false;
    }
  }
}
