import 'package:material_ui/material_ui.dart';

import 'package:the_blue_pocket/features/timetable/data/timetable_models.dart';
import 'package:the_blue_pocket/l10n/locale_provider.dart';
import 'package:the_blue_pocket/shared/campus/time_format.dart';

String dayName(Translate t, int weekday) => t('timetable_day_$weekday');

String dayShortName(Translate t, int weekday) =>
    t('timetable_day_short_$weekday');

/// "Today", "Tomorrow" or the weekday name for a class [day], given campus
/// [today] at midnight.
String relativeDayLabel(Translate t, DateTime day, DateTime today) =>
    switch (day.difference(today).inDays) {
      0 => t('timetable_today'),
      1 => t('timetable_tomorrow'),
      _ => dayName(t, day.weekday),
    };

/// Null for [ClassKind.other], whose raw source tag is too inconsistent to show.
String? kindLabel(Translate t, ClassKind kind) => switch (kind) {
  ClassKind.lecture => t('timetable_kind_lecture'),
  ClassKind.lab => t('timetable_kind_lab'),
  ClassKind.tutorial => t('timetable_kind_tutorial'),
  ClassKind.online => t('timetable_kind_online'),
  ClassKind.other => null,
};

/// Like [kindLabel], but names [ClassKind.other] too, for pickers.
String kindName(Translate t, ClassKind kind) =>
    kindLabel(t, kind) ?? t('timetable_kind_other');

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
String semesterLabel(Translate t, SemesterEntry semester) {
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
    'bachelor' => t('timetable_level_bachelor'),
    'diploma' => t('timetable_level_diploma'),
    _ => null,
  };
  if (level == null || number == null) return semester.label;
  return t('timetable_semester_label', {'level': level, 'number': number});
}

/// "8:00 AM – 9:50 AM", following the phone's 12/24-hour setting.
String timeRange(BuildContext context, ClassEntry entry) {
  String format(int minutes) =>
      formatTimeLocalized(context, minutesToTimeOfDay(minutes));
  return '${format(entry.start)} – ${format(entry.end)}';
}
