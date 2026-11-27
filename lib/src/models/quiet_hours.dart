import 'package:flutter/foundation.dart';

/// Time window during which notifications should not disturb the user
/// (defaults to 23:00 -> 07:00).
@immutable
class QuietHours {
  const QuietHours({
    this.enabled = true,
    this.startHour = 23,
    this.endHour = 7,
  })  : assert(startHour >= 0 && startHour <= 23),
        assert(endHour >= 0 && endHour <= 23);

  const QuietHours.disabled()
      : enabled = false,
        startHour = 23,
        endHour = 7;

  final bool enabled;
  final int startHour;
  final int endHour;

  /// Returns `true` if [time] falls inside the quiet window.
  bool isQuiet(DateTime time) {
    if (!enabled || startHour == endHour) return false;
    final h = time.hour;
    if (startHour < endHour) {
      return h >= startHour && h < endHour;
    }
    // Midnight wrap-around (e.g., 23:00 -> 07:00).
    return h >= startHour || h < endHour;
  }

  /// Shifts [scheduled] out of quiet hours to the next allowed `endHour:00`
  /// if it falls inside the quiet window; otherwise returns [scheduled] as-is.
  DateTime adjustToAllowed(DateTime scheduled) {
    if (!isQuiet(scheduled)) return scheduled;
    if (startHour > endHour && scheduled.hour >= startHour) {
      // Late evening (e.g. 23:30) -> next morning at endHour:00.
      final nextDay = scheduled.add(const Duration(days: 1));
      return DateTime(nextDay.year, nextDay.month, nextDay.day, endHour);
    }
    return DateTime(scheduled.year, scheduled.month, scheduled.day, endHour);
  }
}
