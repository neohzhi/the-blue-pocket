import 'package:the_blue_pocket/features/timetable/data/timetable_models.dart';

/// Every [DateTime] in the timetable code is a campus wall-clock value stored
/// as a UTC-typed [DateTime]. Arithmetic on it is then immune to the phone's
/// timezone and daylight saving; `toCampusTime` output is normalised with
/// [campusClock].
DateTime campusClock(DateTime campusTime) => DateTime.utc(
  campusTime.year,
  campusTime.month,
  campusTime.day,
  campusTime.hour,
  campusTime.minute,
);

/// Classes on [weekday] (1 = Monday), earliest first.
List<ClassEntry> classesOnDay(List<ClassEntry> classes, int weekday) =>
    classes.where((c) => c.day == weekday).toList()
      ..sort((a, b) => a.start.compareTo(b.start));

class UpcomingClass {
  final ClassEntry entry;

  /// Campus calendar day of the class, at midnight.
  final DateTime day;

  /// True when the class has started and not yet ended.
  final bool inProgress;

  const UpcomingClass({
    required this.entry,
    required this.day,
    required this.inProgress,
  });
}

/// The class under way now, or else the next one to start, looking up to
/// [lookAheadDays] ahead (a week reaches the same weekday again).
UpcomingClass? nextClass(
  List<ClassEntry> classes,
  DateTime campusNow, {
  int lookAheadDays = 7,
}) {
  final now = campusClock(campusNow);
  final minuteNow = now.hour * 60 + now.minute;
  for (var offset = 0; offset <= lookAheadDays; offset++) {
    final day = DateTime.utc(now.year, now.month, now.day + offset);
    for (final c in classesOnDay(classes, day.weekday)) {
      if (offset == 0 && c.end <= minuteNow) continue;
      return UpcomingClass(
        entry: c,
        day: day,
        inProgress: offset == 0 && c.start <= minuteNow,
      );
    }
  }
  return null;
}

/// Whether reminders are paused on [campusNow]'s day, given the last day of
/// the pause.
bool isPausedOn(DateTime? pausedThrough, DateTime campusNow) {
  if (pausedThrough == null) return false;
  final now = campusClock(campusNow);
  return !pausedThrough.isBefore(DateTime.utc(now.year, now.month, now.day));
}

/// "2026-12-24", for storing a calendar day as text.
String dateKey(DateTime day) =>
    '${day.year.toString().padLeft(4, '0')}-'
    '${day.month.toString().padLeft(2, '0')}-'
    '${day.day.toString().padLeft(2, '0')}';

/// The inverse of [dateKey] as a UTC-typed day; null for anything else.
DateTime? parseDateKey(String? key) {
  final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(key ?? '');
  if (match == null) return null;
  final day = DateTime.utc(
    int.parse(match[1]!),
    int.parse(match[2]!),
    int.parse(match[3]!),
  );
  return dateKey(day) == key ? day : null;
}
