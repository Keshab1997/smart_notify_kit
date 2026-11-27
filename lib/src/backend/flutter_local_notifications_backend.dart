import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../models/reminder_spec.dart';
import 'notification_backend.dart';

/// Production [NotificationBackend] backed by `flutter_local_notifications`.
///
/// Automatically guards Web and unsupported platforms so apps and tests never
/// crash on missing platform channels.
class FlutterLocalNotificationsBackend implements NotificationBackend {
  FlutterLocalNotificationsBackend({
    FlutterLocalNotificationsPlugin? plugin,
  }) : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  bool _initialized = false;

  @override
  bool get isPlatformSupported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  @override
  Future<void> initialize({
    String androidSmallIcon = '@mipmap/ic_launcher',
    void Function(String? payload)? onNotificationTap,
  }) async {
    if (!isPlatformSupported || _initialized) return;
    tz_data.initializeTimeZones();

    final settings = InitializationSettings(
      android: AndroidInitializationSettings(androidSmallIcon),
      iOS: const DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      ),
    );

    await _plugin.initialize(
      settings,
      onDidReceiveNotificationResponse: (response) {
        onNotificationTap?.call(response.payload);
      },
    );
    _initialized = true;
  }

  @override
  Future<bool> requestPermission() async {
    if (!isPlatformSupported) return false;
    if (defaultTargetPlatform == TargetPlatform.android) {
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      final granted = await android?.requestNotificationsPermission();
      return granted ?? true;
    }
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      final ios = _plugin.resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin>();
      final granted = await ios?.requestPermissions(
        alert: true,
        badge: true,
        sound: true,
      );
      return granted ?? false;
    }
    return false;
  }

  @override
  Future<void> showInstant({
    required int id,
    required String title,
    required String body,
    String channelId = 'smart_notify_default',
    String channelName = 'Reminders',
    String? payload,
  }) async {
    if (!isPlatformSupported) return;
    await _plugin.show(
      id,
      title,
      body,
      NotificationDetails(
        android: AndroidNotificationDetails(
          channelId,
          channelName,
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: const DarwinNotificationDetails(),
      ),
      payload: payload,
    );
  }

  @override
  Future<void> schedule(ScheduledNotification notification) async {
    if (!isPlatformSupported) return;
    final target = tz.TZDateTime.from(notification.scheduledAt, tz.local);
    await _plugin.zonedSchedule(
      notification.id,
      notification.title,
      notification.body,
      target,
      NotificationDetails(
        android: AndroidNotificationDetails(
          notification.channelId,
          notification.channelName,
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: const DarwinNotificationDetails(),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents:
          notification.repeatsDaily ? DateTimeComponents.time : null,
      payload: notification.payload,
    );
  }

  @override
  Future<void> cancel(int id) async {
    if (!isPlatformSupported) return;
    await _plugin.cancel(id);
  }

  @override
  Future<void> cancelAll() async {
    if (!isPlatformSupported) return;
    await _plugin.cancelAll();
  }
}
