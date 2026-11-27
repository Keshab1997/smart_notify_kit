import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_notify_kit/smart_notify_kit.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  group('QuietHours', () {
    test('detects wrap-around quiet hours and shifts to morning endHour', () {
      const quiet = QuietHours(startHour: 23, endHour: 7);

      expect(quiet.isQuiet(DateTime(2026, 11, 27, 23, 30)), isTrue);
      expect(quiet.isQuiet(DateTime(2026, 11, 28, 3, 0)), isTrue);
      expect(quiet.isQuiet(DateTime(2026, 11, 28, 7, 0)), isFalse);
      expect(quiet.isQuiet(DateTime(2026, 11, 28, 21, 0)), isFalse);

      final lateAdjusted = quiet.adjustToAllowed(DateTime(2026, 11, 27, 23, 45));
      expect(lateAdjusted, DateTime(2026, 11, 28, 7, 0));

      final earlyAdjusted = quiet.adjustToAllowed(DateTime(2026, 11, 28, 4, 15));
      expect(earlyAdjusted, DateTime(2026, 11, 28, 7, 0));
    });
  });

  group('SmartNotifyController', () {
    test('schedules daily reminder respecting quiet hours and persists state',
        () async {
      final now = DateTime(2026, 11, 27, 14, 0);
      final backend = FakeNotificationBackend();
      final controller = SmartNotifyController(
        backend: backend,
        clock: () => now,
      );
      await controller.init();

      // Requesting 23:30 gets shifted to 07:00 next morning!
      final scheduledAt = await controller.scheduleDailyReminder(
        title: 'খরচ লিখুন',
        body: 'আজকের হিসাব আপডেট করুন',
        time: const TimeOfDay(hour: 23, minute: 30),
      );

      expect(scheduledAt, DateTime(2026, 11, 28, 7, 0));
      expect(controller.isEnabled, isTrue);
      expect(backend.scheduled.length, 1);
      expect(backend.scheduled.first.repeatsDaily, isTrue);

      await controller.disableDailyReminder();
      expect(controller.isEnabled, isFalse);
      expect(backend.scheduled, isEmpty);
    });

    test('schedules future deadline reminders and skips past offsets', () async {
      final now = DateTime(2026, 11, 27, 10, 0);
      final backend = FakeNotificationBackend();
      final controller = SmartNotifyController(
        backend: backend,
        clock: () => now,
      );
      await controller.init();

      // Deadline is 2 days away -> 3-day offset is in the past (skipped),
      // 1-day offset (Nov 28 at 09:00) is scheduled!
      final scheduled = await controller.scheduleDeadlineReminders(
        DeadlineReminderSpec(
          baseId: 5000,
          title: 'WBPSC Clerkship',
          deadlineDate: DateTime(2026, 11, 29),
          daysBefore: const [3, 1],
        ),
        strings: const NotifyStrings.bn(),
      );

      expect(scheduled.length, 1);
      expect(scheduled.first.id, 5001);
      expect(scheduled.first.scheduledAt, DateTime(2026, 11, 28, 9, 0));
      expect(scheduled.first.body, contains('আগামীকাল'));
    });
  });

  group('ReminderSettingsTile', () {
    testWidgets('shows Bangla permission pre-dialog and enables reminder',
        (tester) async {
      final backend = FakeNotificationBackend(permissionToReturn: true);
      final controller = SmartNotifyController(
        backend: backend,
        clock: () => DateTime(2026, 11, 27, 12, 0),
      );
      await controller.init();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ReminderSettingsTile(
              controller: controller,
              reminderTitle: 'খরচ লিখুন',
              reminderBody: 'আজকের খরচ যোগ করতে ভুলবেন না!',
              strings: const NotifyStrings.bn(),
            ),
          ),
        ),
      );

      expect(find.text('দৈনিক রিমাইন্ডার'), findsOneWidget);
      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();

      // Friendly Bangla pre-dialog appears first.
      expect(find.text('গুরুত্বপূর্ণ রিমাইন্ডার পেতে চান?'), findsOneWidget);
      await tester.tap(find.text('চালু করুন'));
      await tester.pumpAndSettle();

      expect(backend.permissionCalls, 1);
      expect(controller.isEnabled, isTrue);
      expect(backend.scheduled.length, 1);
      expect(find.text('সময় বদলান'), findsOneWidget);
    });
  });
}
