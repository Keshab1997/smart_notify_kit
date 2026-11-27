import 'package:flutter/foundation.dart';

/// Describes a scheduled notification stored/inspected by [NotificationBackend].
@immutable
class ScheduledNotification {
  const ScheduledNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.scheduledAt,
    required this.repeatsDaily,
    this.channelId = 'smart_notify_default',
    this.channelName = 'Reminders',
    this.payload,
  });

  final int id;
  final String title;
  final String body;
  final DateTime scheduledAt;
  final bool repeatsDaily;
  final String channelId;
  final String channelName;
  final String? payload;
}

/// Specification for scheduling deadline reminders (e.g., job/exam last date).
@immutable
class DeadlineReminderSpec {
  const DeadlineReminderSpec({
    required this.baseId,
    required this.title,
    required this.deadlineDate,
    this.daysBefore = const <int>[3, 1],
    this.alertHour = 9,
    this.alertMinute = 0,
    this.payload,
    this.channelId = 'smart_notify_deadlines',
    this.channelName = 'Deadline Alerts',
  });

  /// Base notification ID. Each offset uses `baseId + index`.
  final int baseId;
  final String title;
  final DateTime deadlineDate;
  final List<int> daysBefore;
  final int alertHour;
  final int alertMinute;
  final String? payload;
  final String channelId;
  final String channelName;
}
