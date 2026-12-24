import 'package:the_blue_pocket/features/timetable/data/timetable_models.dart';
import 'package:the_blue_pocket/features/timetable/timetable_schedule.dart';

/// Reserved for the "open the app to keep reminders" notification.
const int kRefreshNotificationId = 1;

class PlannedReminder {
  /// Stable for a class on a day, so re-planning replaces rather than
  /// duplicates.
  final int id;

  /// Campus wall-clock time to notify.
  final DateTime fireAt;

  /// Campus calendar day of the class, at midnight.
  final DateTime day;
  final ClassEntry entry;

  const PlannedReminder({
    required this.id,
    required this.fireAt,
    required this.day,
    required this.entry,
  });
}

class ReminderPlan {
  final List<PlannedReminder> reminders;

  /// When the plan runs out and the person should be nudged to reopen the app;
  /// null when there is nothing to nudge about.
  final DateTime? refreshAt;

  const ReminderPlan({required this.reminders, required this.refreshAt});
}

/// A 31-bit string hash, never below 2. Dart has no stable string hash, and
/// platform notification ids must survive restarts. Kept small enough that the
/// arithmetic is exact on every platform.
int reminderId(String classKey, DateTime day) {
  var hash = 7;
  for (final unit
      in '$classKey@${day.year}-${day.month}-${day.day}'.codeUnits) {
    hash = (hash * 31 + unit) & 0x7fffffff;
  }
  return hash % 0x7ffffffd + 2;
}

/// Reminders for the next [horizonDays] days, nearest first and at most
/// [maxReminders] of them (iOS keeps only 64 pending notifications). Anything
/// whose reminder time has already passed is left out, as is every class on or
/// before [pausedThrough] (a campus calendar day).
///
/// If a pause leaves nothing to plan, [ReminderPlan.refreshAt] is the morning
/// after it ends, so the person is nudged to reopen the app and resume.
ReminderPlan planReminders({
  required List<ClassEntry> classes,
  required DateTime campusNow,
  required Duration lead,
  required int horizonDays,
  required int maxReminders,
  DateTime? pausedThrough,
}) {
  final today = DateTime.utc(campusNow.year, campusNow.month, campusNow.day);
  final nowInstant = DateTime.utc(
    campusNow.year,
    campusNow.month,
    campusNow.day,
    campusNow.hour,
    campusNow.minute,
    campusNow.second,
    campusNow.millisecond,
  );
  final horizonEnd = DateTime.utc(
    today.year,
    today.month,
    today.day + horizonDays,
  );
  final resumeDay = pausedThrough == null
      ? null
      : DateTime.utc(
          pausedThrough.year,
          pausedThrough.month,
          pausedThrough.day + 1,
        );
  final all = <PlannedReminder>[];
  // Scan through horizonDays inclusive so a class just after midnight on day
  // horizonDays whose reminder wraps into the evening of day horizonDays - 1
  // is still included.
  for (var offset = 0; offset <= horizonDays; offset++) {
    final day = DateTime.utc(today.year, today.month, today.day + offset);
    for (final c in classesOnDay(classes, day.weekday)) {
      final fireAt = day.add(Duration(minutes: c.start)).subtract(lead);
      final fireDay = DateTime.utc(fireAt.year, fireAt.month, fireAt.day);
      if (resumeDay != null && fireDay.isBefore(resumeDay)) continue;
      if (!fireAt.isAfter(nowInstant) || !fireAt.isBefore(horizonEnd)) continue;
      all.add(
        PlannedReminder(
          id: reminderId(c.key, day),
          fireAt: fireAt,
          day: day,
          entry: c,
        ),
      );
    }
  }
  all.sort((a, b) => a.fireAt.compareTo(b.fireAt));
  final truncated = all.length > maxReminders;
  final reminders = truncated ? all.sublist(0, maxReminders) : all;
  if (reminders.isEmpty) {
    final nudge = resumeDay == null || classes.isEmpty
        ? null
        : _refreshNudgeFor(resumeDay, nowInstant);
    return ReminderPlan(reminders: const [], refreshAt: nudge);
  }
  return ReminderPlan(
    reminders: reminders,
    refreshAt: truncated
        ? reminders.last.fireAt
        : _refreshNudgeFor(horizonEnd, nowInstant),
  );
}

/// Evening before [targetDay] (20:00) so the person is nudged before 08:00 AM
/// classes; falls back to 07:00 on [targetDay] if that evening has already
/// passed.
DateTime? _refreshNudgeFor(DateTime targetDay, DateTime nowInstant) {
  final evening = DateTime.utc(
    targetDay.year,
    targetDay.month,
    targetDay.day - 1,
    20,
  );
  if (evening.isAfter(nowInstant)) return evening;
  final morning = DateTime.utc(
    targetDay.year,
    targetDay.month,
    targetDay.day,
    7,
  );
  return morning.isAfter(nowInstant) ? morning : null;
}
