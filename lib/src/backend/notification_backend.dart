import '../models/reminder_spec.dart';

/// Platform abstraction over `flutter_local_notifications` so all scheduling
/// logic and widgets remain 100% deterministic in unit & widget tests.
abstract class NotificationBackend {
  bool get isPlatformSupported;

  Future<void> initialize({
    String androidSmallIcon = '@mipmap/ic_launcher',
    void Function(String? payload)? onNotificationTap,
  });

  Future<bool> requestPermission();

  Future<void> showInstant({
    required int id,
    required String title,
    required String body,
    String channelId = 'smart_notify_default',
    String channelName = 'Reminders',
    String? payload,
  });

  Future<void> schedule(ScheduledNotification notification);

  Future<void> cancel(int id);

  Future<void> cancelAll();
}

/// Deterministic in-memory [NotificationBackend] for tests and previews.
class FakeNotificationBackend implements NotificationBackend {
  FakeNotificationBackend({
    this.isPlatformSupported = true,
    this.permissionToReturn = true,
  });

  @override
  bool isPlatformSupported;

  bool permissionToReturn;
  int initializeCalls = 0;
  int permissionCalls = 0;
  final List<ScheduledNotification> scheduled = <ScheduledNotification>[];
  final List<ScheduledNotification> shownInstant = <ScheduledNotification>[];
  final List<int> cancelledIds = <int>[];
  int cancelAllCalls = 0;

  @override
  Future<void> initialize({
    String androidSmallIcon = '@mipmap/ic_launcher',
    void Function(String? payload)? onNotificationTap,
  }) async {
    initializeCalls++;
  }

  @override
  Future<bool> requestPermission() async {
    permissionCalls++;
    return permissionToReturn;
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
    shownInstant.add(
      ScheduledNotification(
        id: id,
        title: title,
        body: body,
        scheduledAt: DateTime.now(),
        repeatsDaily: false,
        channelId: channelId,
        channelName: channelName,
        payload: payload,
      ),
    );
  }

  @override
  Future<void> schedule(ScheduledNotification notification) async {
    scheduled.removeWhere((n) => n.id == notification.id);
    scheduled.add(notification);
  }

  @override
  Future<void> cancel(int id) async {
    cancelledIds.add(id);
    scheduled.removeWhere((n) => n.id == id);
  }

  @override
  Future<void> cancelAll() async {
    cancelAllCalls++;
    scheduled.clear();
  }
}
