/// Turns the timetable into an iCalendar (RFC 5545) file that calendar apps
/// import. No Flutter imports, so it is unit-tested on its own.
library;

import 'dart:convert';

import 'package:the_blue_pocket/features/timetable/data/timetable_models.dart';

const _tzid = 'Asia/Kuala_Lumpur';
const _crlf = '\r\n';
const _campusOffset = Duration(hours: 8);
const _weekdayCodes = ['MO', 'TU', 'WE', 'TH', 'FR', 'SA', 'SU'];

/// Campus time never changes its offset, so one fixed rule describes it.
const _timezone = [
  'BEGIN:VTIMEZONE',
  'TZID:$_tzid',
  'BEGIN:STANDARD',
  'DTSTART:19700101T000000',
  'TZOFFSETFROM:+0800',
  'TZOFFSETTO:+0800',
  'TZNAME:MYT',
  'END:STANDARD',
  'END:VTIMEZONE',
];

/// One weekly event per class.
///
/// The timetable has no semester dates, so the first occurrence is the first
/// matching weekday on or after [startDate] (a date held in a UTC-typed
/// [DateTime], campus calendar day). It repeats through the campus day [until]
/// (same form), or for [weeks] weeks, or with no end when neither is given;
/// give at most one. A class with no occurrence by [until] is left out.
///
/// Events keep one UID per class key, so importing a newer file updates the
/// events from the older one instead of duplicating them. [stamp] is when the
/// file was made (UTC). [describe] may add a description line per class.
String buildTimetableCalendar({
  required List<ClassEntry> classes,
  required String name,
  required DateTime startDate,
  required DateTime stamp,
  int? weeks,
  DateTime? until,
  String? Function(ClassEntry)? describe,
}) {
  assert(weeks == null || weeks > 0, 'weeks must be positive');
  assert(weeks == null || until == null, 'give weeks or until, not both');
  final firstDay = DateTime.utc(startDate.year, startDate.month, startDate.day);
  final lastDay = until == null
      ? null
      : DateTime.utc(until.year, until.month, until.day);
  final ordered = [...classes]
    ..sort((a, b) => a.day != b.day ? a.day - b.day : a.start - b.start);

  final lines = <String>[
    'BEGIN:VCALENDAR',
    'VERSION:2.0',
    'PRODID:-//The Blue Pocket//Timetable//EN',
    'CALSCALE:GREGORIAN',
    'METHOD:PUBLISH',
    'X-WR-CALNAME:${_escape(name)}',
    'X-WR-TIMEZONE:$_tzid',
    ..._timezone,
    for (final c in ordered)
      ..._event(c, firstDay, stamp.toUtc(), weeks, lastDay, describe?.call(c)),
    'END:VCALENDAR',
  ];
  return '${lines.map(_fold).join(_crlf)}$_crlf';
}

List<String> _event(
  ClassEntry c,
  DateTime firstDay,
  DateTime stamp,
  int? weeks,
  DateTime? lastDay,
  String? description,
) {
  final day = firstDay.add(Duration(days: (c.day - firstDay.weekday) % 7));
  if (lastDay != null && day.isAfter(lastDay)) return const [];
  final room = c.room;
  return [
    'BEGIN:VEVENT',
    'UID:${_uid(c.key)}@thebluepocket.app',
    'DTSTAMP:${_utc(stamp)}',
    'DTSTART;TZID=$_tzid:${_local(day, c.start)}',
    'DTEND;TZID=$_tzid:${_local(day, c.end)}',
    'RRULE:FREQ=WEEKLY;BYDAY=${_weekdayCodes[c.day - 1]}'
        '${weeks == null ? '' : ';COUNT=$weeks'}'
        '${lastDay == null ? '' : ';UNTIL=${_endOfDayUtc(lastDay)}'}',
    'SUMMARY:${_escape(c.name)}',
    if (room != null && room.isNotEmpty) 'LOCATION:${_escape(room)}',
    if (description != null && description.isNotEmpty)
      'DESCRIPTION:${_escape(description)}',
    'END:VEVENT',
  ];
}

/// The last second of a campus day as UTC, which RFC 5545 requires for UNTIL
/// when the start has a time zone.
String _endOfDayUtc(DateTime day) => _utc(
  day
      .add(const Duration(hours: 23, minutes: 59, seconds: 59))
      .subtract(_campusOffset),
);

String _two(int v) => v.toString().padLeft(2, '0');

String _date(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}'
    '${_two(d.month)}${_two(d.day)}';

/// [minutes] after midnight on [day], rolling into the next day if needed.
String _local(DateTime day, int minutes) {
  final at = day.add(Duration(minutes: minutes));
  return '${_date(at)}T${_two(at.hour)}${_two(at.minute)}00';
}

String _utc(DateTime t) =>
    '${_date(t)}T${_two(t.hour)}${_two(t.minute)}${_two(t.second)}Z';

/// A class key as a UID: only characters every calendar app accepts.
String _uid(String key) => key.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '-');

/// TEXT values: backslash, semicolon, comma and line breaks are escaped.
String _escape(String value) => value
    .replaceAll(r'\', r'\\')
    .replaceAll(';', r'\;')
    .replaceAll(',', r'\,')
    .replaceAll('\r\n', '\n')
    .replaceAll('\n', r'\n');

/// Lines are limited to 75 octets; a longer one continues on the next line
/// after a space. Splits fall between characters, never inside one.
String _fold(String line) {
  if (utf8.encode(line).length <= 75) return line;
  final out = StringBuffer();
  var used = 0;
  var limit = 75;
  for (final rune in line.runes) {
    final char = String.fromCharCode(rune);
    final size = utf8.encode(char).length;
    if (used + size > limit) {
      out.write('$_crlf ');
      used = 0;
      limit = 74; // the leading space takes one octet
    }
    out.write(char);
    used += size;
  }
  return out.toString();
}
