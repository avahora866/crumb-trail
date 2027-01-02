import 'package:crumb_trail/state/meal_alerts.dart';
import 'package:crumb_trail/state/timer_alerts.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';

/// The real notification code against a stand-in for Android's side of the
/// plugin.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('dexterous.com/flutter/local_notifications');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  test('replaces what is waiting, leaves timers alone, opens on tap', () async {
    AndroidFlutterLocalNotificationsPlugin.registerWith();
    final waiting = <int, Map<Object?, Object?>>{};
    var initialised = 0;
    messenger.setMockMethodCallHandler(channel, (call) async {
      final args = call.arguments;
      switch (call.method) {
        case 'initialize':
          initialised++;
          return true;
        case 'canScheduleExactNotifications':
        case 'areNotificationsEnabled':
        case 'requestNotificationsPermission':
          return true;
        case 'zonedSchedule':
          waiting[(args as Map)['id'] as int] = args;
        case 'cancel':
          waiting.remove((args as Map)['id']);
        case 'pendingNotificationRequests':
          return [
            for (final w in waiting.values)
              {
                'id': w['id'],
                'title': w['title'],
                'body': w['body'],
                'payload': w['payload'],
              },
          ];
        case 'getNotificationAppLaunchDetails':
          return {'notificationLaunchedApp': false};
      }
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    final timers = LocalTimerAlerts();
    final meals = LocalMealAlerts();
    var opened = 0;
    await meals.start(() => opened++);
    final soon = DateTime.now().add(const Duration(days: 1));
    await timers.schedule(1, soon, 'Step 1 timer is up', '');
    MealAlert alert(int day, String title) => (
      id: 1000000 + day,
      at: soon.add(Duration(days: day)),
      title: title,
      body: 'Dinner: Chilli',
    );
    await meals.replaceAll([alert(1, 'A'), alert(2, 'B')]);
    expect(waiting.keys, unorderedEquals([1, 1000001, 1000002]));

    // Two changes at once: the later one wins.
    final first = meals.replaceAll([alert(1, 'old'), alert(2, 'old')]);
    final second = meals.replaceAll([alert(2, 'new'), alert(3, 'new')]);
    await Future.wait([first, second]);
    expect(waiting.keys, unorderedEquals([1, 1000002, 1000003]));
    expect(waiting[1000002]!['title'], 'new');

    await meals.replaceAll(const []);
    expect(waiting.keys, [1]);
    expect(await meals.allowed(), isTrue);
    expect(initialised, 1);

    Future<void> tap(String? payload) => messenger.handlePlatformMessage(
      channel.name,
      channel.codec.encodeMethodCall(
        MethodCall('didReceiveNotificationResponse', {
          'notificationId': 1,
          'notificationResponseType': 0,
          'payload': payload,
        }),
      ),
      (_) {},
    );
    await tap(null);
    expect(opened, 0);
    await tap('meal_plan');
    expect(opened, 1);
  });
}
