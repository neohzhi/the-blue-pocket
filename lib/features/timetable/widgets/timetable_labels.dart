import 'package:material_ui/material_ui.dart';

import 'package:the_blue_pocket/features/timetable/data/timetable_models.dart';
import 'package:the_blue_pocket/l10n/l10n.dart';
import 'package:the_blue_pocket/shared/campus/time_format.dart';

String dayName(AppLocalizations l10n, int weekday) => switch (weekday) {
  DateTime.monday => l10n.timetable_day_1,
  DateTime.tuesday => l10n.timetable_day_2,
  DateTime.wednesday => l10n.timetable_day_3,
  DateTime.thursday => l10n.timetable_day_4,
  DateTime.friday => l10n.timetable_day_5,
  DateTime.saturday => l10n.timetable_day_6,
  DateTime.sunday => l10n.timetable_day_7,
  _ => throw RangeError.range(
    weekday,
    DateTime.monday,
    DateTime.sunday,
    'weekday',
  ),
};

String dayShortName(AppLocalizations l10n, int weekday) => switch (weekday) {
  DateTime.monday => l10n.timetable_day_short_1,
  DateTime.tuesday => l10n.timetable_day_short_2,
  DateTime.wednesday => l10n.timetable_day_short_3,
  DateTime.thursday => l10n.timetable_day_short_4,
  DateTime.friday => l10n.timetable_day_short_5,
  DateTime.saturday => l10n.timetable_day_short_6,
  DateTime.sunday => l10n.timetable_day_short_7,
  _ => throw RangeError.range(
    weekday,
    DateTime.monday,
    DateTime.sunday,
    'weekday',
  ),
};

/// "Today", "Tomorrow" or the weekday name for a class [day], given campus
/// [today] at midnight.
String relativeDayLabel(AppLocalizations l10n, DateTime day, DateTime today) =>
    switch (day.difference(today).inDays) {
      0 => l10n.timetable_today,
      1 => l10n.timetable_tomorrow,
      _ => dayName(l10n, day.weekday),
    };

/// Null for [ClassKind.other], whose raw source tag is too inconsistent to show.
String? kindLabel(AppLocalizations l10n, ClassKind kind) => switch (kind) {
  ClassKind.lecture => l10n.timetable_kind_lecture,
  ClassKind.lab => l10n.timetable_kind_lab,
  ClassKind.tutorial => l10n.timetable_kind_tutorial,
  ClassKind.online => l10n.timetable_kind_online,
  ClassKind.other => null,
};

/// Like [kindLabel], but names [ClassKind.other] too, for pickers.
String kindName(AppLocalizations l10n, ClassKind kind) =>
    kindLabel(l10n, kind) ?? l10n.timetable_kind_other;

IconData kindIcon(ClassKind kind) => switch (kind) {
  ClassKind.lecture => Icons.menu_book_outlined,
  ClassKind.lab => Icons.science_outlined,
  ClassKind.tutorial => Icons.groups_outlined,
  ClassKind.online => Icons.videocam_outlined,
  ClassKind.other => Icons.event_outlined,
};

final _semesterIdPattern = RegExp(
  r'-s(\d+)-(bachelor|diploma)$',
  caseSensitive: false,
);
final _semesterLabelPattern = RegExp(
  r'^(Bachelor|Diploma),\s*Semester\s+(\d+)$',
  caseSensitive: false,
);

/// Localized label for a bundled semester entry, falling back to its stored
/// [SemesterEntry.label] when it does not match a known pattern.
String semesterLabel(AppLocalizations l10n, SemesterEntry semester) {
  final idMatch = _semesterIdPattern.firstMatch(semester.id);
  final String? levelKey;
  final String? number;
  if (idMatch != null) {
    number = idMatch.group(1);
    levelKey = idMatch.group(2)!.toLowerCase();
  } else {
    final labelMatch = _semesterLabelPattern.firstMatch(semester.label);
    if (labelMatch == null) return semester.label;
    levelKey = labelMatch.group(1)!.toLowerCase();
    number = labelMatch.group(2);
  }
  final level = switch (levelKey) {
    'bachelor' => l10n.timetable_level_bachelor,
    'diploma' => l10n.timetable_level_diploma,
    _ => null,
  };
  if (level == null || number == null) return semester.label;
  return l10n.timetable_semester_label(level, number);
}

/// "8:00 AM – 9:50 AM", following the phone's 12/24-hour setting.
String timeRange(BuildContext context, ClassEntry entry) {
  String format(int minutes) =>
      formatTimeLocalized(context, minutesToTimeOfDay(minutes));
  return '${format(entry.start)} – ${format(entry.end)}';
}
