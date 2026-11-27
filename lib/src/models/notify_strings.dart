import 'package:flutter/foundation.dart';

/// User-facing strings for permission pre-dialogs and reminder settings UI.
@immutable
class NotifyStrings {
  const NotifyStrings({
    required this.permissionTitle,
    required this.permissionBody,
    required this.allowButton,
    required this.laterButton,
    required this.reminderTileTitle,
    required this.reminderEnabledSubtitle,
    required this.reminderDisabledSubtitle,
    required this.changeTimeLabel,
    required this.deadlineTomorrowBody,
    required this.deadlineDaysLeftBuilder,
  });

  /// English preset.
  const NotifyStrings.en()
      : permissionTitle = 'Stay on track with helpful reminders?',
        permissionBody =
            'Get gentle daily nudges and important deadline alerts. Quiet hours protect your sleep (11 PM – 7 AM).',
        allowButton = 'Allow Reminders',
        laterButton = 'Not now',
        reminderTileTitle = 'Daily Reminder',
        reminderEnabledSubtitle = 'Scheduled daily at',
        reminderDisabledSubtitle = 'Off — tap switch to enable',
        changeTimeLabel = 'Change time',
        deadlineTomorrowBody = 'Last date is tomorrow! Don\'t miss out.',
        deadlineDaysLeftBuilder = _enDaysLeft;

  /// Bengali (বাংলা) preset.
  const NotifyStrings.bn()
      : permissionTitle = 'গুরুত্বপূর্ণ রিমাইন্ডার পেতে চান?',
        permissionBody =
            'দৈনিক রিমাইন্ডার ও শেষ তারিখের অ্যালার্ট সময়মতো পেয়ে যান। রাত ১১টা থেকে সকাল ৭টা পর্যন্ত কোনো নোটিফিকেশন বিরক্ত করবে না।',
        allowButton = 'চালু করুন',
        laterButton = 'পরে',
        reminderTileTitle = 'দৈনিক রিমাইন্ডার',
        reminderEnabledSubtitle = 'প্রতিদিন সময়:',
        reminderDisabledSubtitle = 'বন্ধ আছে — চালু করতে ট্যাপ করুন',
        changeTimeLabel = 'সময় বদলান',
        deadlineTomorrowBody = 'আগামীকালই শেষ তারিখ! মিস করবেন না।',
        deadlineDaysLeftBuilder = _bnDaysLeft;

  static String _enDaysLeft(int days) => '$days days left before the deadline.';

  static String _bnDaysLeft(int days) =>
      'শেষ তারিখের আর $days দিন বাকি আছে।';

  final String permissionTitle;
  final String permissionBody;
  final String allowButton;
  final String laterButton;
  final String reminderTileTitle;
  final String reminderEnabledSubtitle;
  final String reminderDisabledSubtitle;
  final String changeTimeLabel;
  final String deadlineTomorrowBody;
  final String Function(int days) deadlineDaysLeftBuilder;
}
