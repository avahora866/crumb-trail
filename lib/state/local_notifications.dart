import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// The notification plugin, set up once for cooking timers and the daily
/// meal plan alike: a second set-up would replace the tap handler.
class LocalNotifications {
  LocalNotifications._();
  static final instance = LocalNotifications._();

  final plugin = FlutterLocalNotificationsPlugin();
  Future<bool>? _ready;

  /// Called with the payload of a notification tapped while the app runs.
  void Function(String? payload)? onTap;

  AndroidFlutterLocalNotificationsPlugin? get android => plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  Future<bool> init() => _ready ??= plugin
      .initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        ),
        onDidReceiveNotificationResponse: (r) => onTap?.call(r.payload),
      )
      .then((ok) => ok ?? false);

  /// Exact where allowed, so battery saving does not hold it back.
  Future<AndroidScheduleMode> scheduleMode() async =>
      await android?.canScheduleExactNotifications() ?? false
      ? AndroidScheduleMode.exactAllowWhileIdle
      : AndroidScheduleMode.inexactAllowWhileIdle;
}
