import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'backend/flutter_local_notifications_backend.dart';
import 'backend/notification_backend.dart';
import 'models/notify_strings.dart';
import 'models/quiet_hours.dart';
import 'models/reminder_spec.dart';

/// Central controller for local reminders, daily streaks, and deadline alerts.
class SmartNotifyController extends ChangeNotifier {
  SmartNotifyController({
    NotificationBackend? backend,
    this.quietHours = const QuietHours(),
    this.defaultDailyId = 1001,
    this.storagePrefix = 'smart_notify_kit',
    DateTime Function()? clock,
  })  : _backend = backend ?? FlutterLocalNotificationsBackend(),
        _clock = clock ?? DateTime.now;

  final NotificationBackend _backend;
  final QuietHours quietHours;
  final int defaultDailyId;
  final String storagePrefix;
  final DateTime Function() _clock;

  bool _initialized = false;
  bool _enabled = false;
  TimeOfDay _dailyTime = const TimeOfDay(hour: 21, minute: 0);
  bool _permissionGranted = false;

  bool get isInitialized => _initialized;
  bool get isEnabled => _enabled;
  bool get permissionGranted => _permissionGranted;
  TimeOfDay get dailyTime => _dailyTime;

  String get _enabledKey => '${storagePrefix}_enabled';
  String get _hourKey => '${storagePrefix}_daily_hour';
  String get _minuteKey => '${storagePrefix}_daily_minute';

  /// Initializes persistence and the notification backend.
  Future<void> init({
    String androidSmallIcon = '@mipmap/ic_launcher',
    void Function(String? payload)? onNotificationTap,
  }) async {
    if (_initialized) return;

    try {
      final prefs = await SharedPreferences.getInstance();
      _enabled = prefs.getBool(_enabledKey) ?? false;
      final h = prefs.getInt(_hourKey);
      final m = prefs.getInt(_minuteKey);
      if (h != null && m != null) {
        _dailyTime = TimeOfDay(hour: h.clamp(0, 23), minute: m.clamp(0, 59));
      }
    } catch (_) {
      // Keep defaults on storage error.
    }

    await _backend.initialize(
      androidSmallIcon: androidSmallIcon,
      onNotificationTap: onNotificationTap,
    );
    _initialized = true;
    notifyListeners();
  }

  /// Shows a friendly EN/বাংলা explanation dialog before asking the OS for
  /// notification permission (significantly boosts Android 13+ opt-in rates).
  Future<bool> requestPermissionWithPrompt(
    BuildContext context, {
    NotifyStrings strings = const NotifyStrings.en(),
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: const Icon(Icons.notifications_active_rounded, size: 32),
        title: Text(strings.permissionTitle),
        content: Text(strings.permissionBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(strings.laterButton),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(strings.allowButton),
          ),
        ],
      ),
    );
    if (confirmed != true) return false;
    return requestPermissionDirect();
  }

  /// Triggers the OS notification permission request directly.
  Future<bool> requestPermissionDirect() async {
    final granted = await _backend.requestPermission();
    _permissionGranted = granted;
    notifyListeners();
    return granted;
  }

  /// Schedules a recurring daily reminder (e.g., daily expense entry or study
  /// streak), automatically respecting [quietHours].
  Future<DateTime> scheduleDailyReminder({
    required String title,
    required String body,
    TimeOfDay? time,
    int? id,
    String channelId = 'smart_notify_daily',
    String channelName = 'Daily Reminders',
    String? payload,
  }) async {
    final chosen = time ?? _dailyTime;
    final now = _clock();
    var candidate = DateTime(
      now.year,
      now.month,
      now.day,
      chosen.hour,
      chosen.minute,
    );
    if (!candidate.isAfter(now)) {
      candidate = candidate.add(const Duration(days: 1));
    }
    final adjusted = quietHours.adjustToAllowed(candidate);

    await _backend.schedule(
      ScheduledNotification(
        id: id ?? defaultDailyId,
        title: title,
        body: body,
        scheduledAt: adjusted,
        repeatsDaily: true,
        channelId: channelId,
        channelName: channelName,
        payload: payload,
      ),
    );

    _dailyTime = TimeOfDay(hour: adjusted.hour, minute: adjusted.minute);
    _enabled = true;
    await _persistState();
    notifyListeners();
    return adjusted;
  }

  /// Disables the default daily reminder and persists the off state.
  Future<void> disableDailyReminder({int? id}) async {
    await _backend.cancel(id ?? defaultDailyId);
    _enabled = false;
    await _persistState();
    notifyListeners();
  }

  /// Schedules one-shot alerts before a deadline (e.g., 3 days & 1 day before
  /// a government job or exam last date).
  ///
  /// Automatically skips alert times already in the past and adjusts any time
  /// falling inside [quietHours]. Returns the list of scheduled notifications.
  Future<List<ScheduledNotification>> scheduleDeadlineReminders(
    DeadlineReminderSpec spec, {
    NotifyStrings strings = const NotifyStrings.en(),
  }) async {
    final now = _clock();
    final created = <ScheduledNotification>[];
    for (var i = 0; i < spec.daysBefore.length; i++) {
      final days = spec.daysBefore[i];
      final targetDay = spec.deadlineDate.subtract(Duration(days: days));
      final raw = DateTime(
        targetDay.year,
        targetDay.month,
        targetDay.day,
        spec.alertHour,
        spec.alertMinute,
      );
      final adjusted = quietHours.adjustToAllowed(raw);
      if (!adjusted.isAfter(now)) continue;

      final body = days == 1
          ? strings.deadlineTomorrowBody
          : strings.deadlineDaysLeftBuilder(days);

      final notification = ScheduledNotification(
        id: spec.baseId + i,
        title: spec.title,
        body: body,
        scheduledAt: adjusted,
        repeatsDaily: false,
        channelId: spec.channelId,
        channelName: spec.channelName,
        payload: spec.payload,
      );
      await _backend.schedule(notification);
      created.add(notification);
    }
    return created;
  }

  /// Cancels all deadline alerts created for [spec].
  Future<void> cancelDeadlineReminders(DeadlineReminderSpec spec) async {
    for (var i = 0; i < spec.daysBefore.length; i++) {
      await _backend.cancel(spec.baseId + i);
    }
  }

  Future<void> showInstant({
    required int id,
    required String title,
    required String body,
    String channelId = 'smart_notify_default',
    String channelName = 'Reminders',
    String? payload,
  }) {
    return _backend.showInstant(
      id: id,
      title: title,
      body: body,
      channelId: channelId,
      channelName: channelName,
      payload: payload,
    );
  }

  Future<void> cancel(int id) => _backend.cancel(id);

  Future<void> cancelAll() async {
    await _backend.cancelAll();
    _enabled = false;
    await _persistState();
    notifyListeners();
  }

  Future<void> _persistState() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_enabledKey, _enabled);
      await prefs.setInt(_hourKey, _dailyTime.hour);
      await prefs.setInt(_minuteKey, _dailyTime.minute);
    } catch (_) {
      // Ignore persistence errors.
    }
  }
}
