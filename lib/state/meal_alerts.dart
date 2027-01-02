import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timezone/timezone.dart' as tz;

import '../data/daos/plan_dao.dart';
import '../domain/meal_plan.dart';
import 'local_notifications.dart';
import 'providers.dart';

/// What the food of [m] is for: "for Mon, Wed, Fri", or "for dinner" when it
/// is eaten the day it is made.
String feedsText(ScheduledMake m) {
  final eats = m.eats;
  if (eats.isEmpty) return 'no meals left';
  if (eats.length == 1 && eats.single.day == m.row.day) {
    return 'for ${Meal.values.byName(m.row.meal).label.toLowerCase()}';
  }
  return 'for ${eats.map((e) => nearDate(e.day, m.row.day)).join(', ')}';
}

/// The notification for [day]: what is still to make, then what to eat. Null
/// when there is neither.
({String title, String body})? mealDigest(
  int day,
  List<ScheduledMake> schedule,
) {
  final makes = [
    for (final m in schedule)
      if (m.row.day == day && !m.row.done) m,
  ];
  final eats = [
    for (final m in schedule)
      if (m.eats.any((e) => e.day == day)) m,
  ];
  if (makes.isEmpty && eats.isEmpty) return null;
  final what = switch (makes) {
    [] => 'nothing to make',
    [final a] => 'make ${a.recipeName}',
    [final a, final b] => 'make ${a.recipeName} and ${b.recipeName}',
    _ => '${makes.length} things to make',
  };
  String eaten(ScheduledMake m) {
    final from = nearDate(m.row.day, day);
    final note = m.row.day == day
        ? ''
        : m.row.done
        ? ' (made $from)'
        : ' (from $from, not ticked off)';
    return '${m.recipeName}$note';
  }

  return (
    title: '${longWeekday(day)}: $what',
    body: [
      for (final m in makes)
        'Make: ${m.recipeName} ×${m.row.servings} (${feedsText(m)})',
      for (final meal in Meal.values)
        for (final m in eats)
          if (m.row.meal == meal.name) '${meal.label}: ${eaten(m)}',
    ].join('\n'),
  );
}

/// A notification to show at [at].
typedef MealAlert = ({int id, DateTime at, String title, String body});

/// Above any cooking timer's id; the day number is added.
const _firstId = 1000000;

/// The notifications still to come: one for each day with something planned,
/// [minutes] after midnight.
List<MealAlert> mealAlerts(
  List<ScheduledMake> schedule, {
  required DateTime now,
  required int minutes,
}) {
  final today = dayOf(now);
  final days = {
    for (final m in schedule) ...[m.row.day, for (final e in m.eats) e.day],
  }.where((d) => d >= today).toList()..sort();
  final out = <MealAlert>[];
  for (final day in days) {
    final d = dateOf(day);
    final at = DateTime(d.year, d.month, d.day, minutes ~/ 60, minutes % 60);
    if (!at.isAfter(now)) continue;
    final text = mealDigest(day, schedule);
    if (text == null) continue;
    out.add((id: _firstId + day, at: at, title: text.title, body: text.body));
  }
  return out;
}

/// The daily meal plan notifications that should be waiting on the phone.
final mealAlertListProvider = FutureProvider<List<MealAlert>>((ref) async {
  ref.watch(todayProvider);
  final now = ref.watch(clockProvider);
  final settings = await ref.watch(settingsProvider.future);
  final schedule = await ref.watch(scheduleProvider.future);
  if (!settings.planAlerts) return const [];
  return mealAlerts(schedule, now: now(), minutes: settings.planAlertMinutes);
});

/// Whether the phone lets the app show notifications.
final mealAlertsAllowedProvider = FutureProvider.autoDispose(
  (ref) => ref.watch(mealAlertsProvider).allowed(),
);

/// Hands the daily meal plan notifications to the phone, which shows them
/// with the app closed and after a restart.
abstract class MealAlerts {
  /// Calls [onTap] when one is tapped, including the one that opened the app.
  Future<void> start(void Function() onTap);

  Future<bool> allowed();

  /// Asks for permission (Android 13+); returns whether it is granted.
  Future<bool> requestPermission();

  /// Opens the phone's notification settings for this app.
  Future<void> openSettings();

  /// Replaces every waiting notification with [alerts].
  Future<void> replaceAll(List<MealAlert> alerts);
}

final mealAlertsProvider = Provider<MealAlerts>(
  (ref) => defaultTargetPlatform == TargetPlatform.android && !kIsWeb
      ? LocalMealAlerts()
      : const NoMealAlerts(),
);

class NoMealAlerts implements MealAlerts {
  const NoMealAlerts();
  @override
  Future<void> start(void Function() onTap) async {}
  @override
  Future<bool> allowed() async => true;
  @override
  Future<bool> requestPermission() async => true;
  @override
  Future<void> openSettings() async {}
  @override
  Future<void> replaceAll(List<MealAlert> alerts) async {}
}

class LocalMealAlerts implements MealAlerts {
  static const _payload = 'meal_plan';
  final _local = LocalNotifications.instance;

  /// Runs one replacement at a time, so an older one cannot finish last.
  Future<void> _queue = Future.value();

  Future<T> _try<T>(T fallback, Future<T> Function() action) async {
    try {
      return await _local.init() ? await action() : fallback;
    } catch (e) {
      debugPrint('Meal plan notifications unavailable: $e');
      return fallback;
    }
  }

  @override
  Future<void> start(void Function() onTap) {
    _local.onTap = (payload) {
      if (payload == _payload) onTap();
    };
    return _try(null, () async {
      final launch = await _local.plugin.getNotificationAppLaunchDetails();
      if (launch != null &&
          launch.didNotificationLaunchApp &&
          launch.notificationResponse?.payload == _payload) {
        onTap();
      }
    });
  }

  @override
  Future<bool> allowed() => _try(
    false,
    () async => await _local.android?.areNotificationsEnabled() ?? false,
  );

  @override
  Future<bool> requestPermission() => _try(
    false,
    () async => await _local.android?.requestNotificationsPermission() ?? false,
  );

  @override
  Future<void> openSettings() =>
      _try(null, () async => _local.plugin.openAppNotificationSettings());

  @override
  Future<void> replaceAll(List<MealAlert> alerts) =>
      _queue = _queue.then((_) => _try(null, () => _replace(alerts)));

  Future<void> _replace(List<MealAlert> alerts) async {
    final keep = {for (final a in alerts) a.id};
    for (final p in await _local.plugin.pendingNotificationRequests()) {
      if (p.payload == _payload && !keep.contains(p.id)) {
        await _local.plugin.cancel(id: p.id);
      }
    }
    if (alerts.isEmpty) return;
    final mode = await _local.scheduleMode();
    for (final a in alerts) {
      await _local.plugin.zonedSchedule(
        id: a.id,
        scheduledDate: tz.TZDateTime.from(a.at.toUtc(), tz.UTC),
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            'meal_plan',
            'Daily meal plan',
            channelDescription: 'What to make and eat today',
            category: AndroidNotificationCategory.reminder,
            // Shows every line when expanded, not only the first.
            styleInformation: BigTextStyleInformation(a.body),
          ),
        ),
        androidScheduleMode: mode,
        title: a.title,
        body: a.body,
        payload: _payload,
      );
    }
  }
}
