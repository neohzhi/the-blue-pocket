import 'package:material_ui/material_ui.dart';

/// Clock-time helpers shared by the bus schedule and the timetable.

int timeOfDayToMinutes(TimeOfDay time) => time.hour * 60 + time.minute;

/// Inverse of [timeOfDayToMinutes]. Wraps [minutes] into a single day.
TimeOfDay minutesToTimeOfDay(int minutes) {
  final wrapped = minutes % 1440;
  return TimeOfDay(hour: wrapped ~/ 60, minute: wrapped % 60);
}

String formatTimeOfDay12h(TimeOfDay time) {
  final hour12 = time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod;
  final minute = time.minute.toString().padLeft(2, '0');
  final period = time.period == DayPeriod.am ? 'AM' : 'PM';
  return '$hour12:$minute $period';
}

/// Formats [time] using the active locale and the system 24-hour setting. The
/// widget keeps [formatTimeOfDay12h].
String formatTimeLocalized(BuildContext context, TimeOfDay time) {
  return MaterialLocalizations.of(context).formatTimeOfDay(
    time,
    alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
  );
}
