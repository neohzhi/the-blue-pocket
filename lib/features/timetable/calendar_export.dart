/// Turns the timetable into an iCalendar (RFC 5545) file that calendar apps
/// import. No Flutter imports, so it is unit-tested on its own.
library;

import 'dart:convert';

import 'package:the_blue_pocket/features/timetable/data/timetable_models.dart';

const _tzid = 'Asia/Kuala_Lumpur';
const _crlf = '\r\n';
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
/// [DateTime], campus calendar day), and it repeats for [weeks] weeks, or with
/// no end when [weeks] is null.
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
  String? Function(ClassEntry)? describe,
}) {
  assert(weeks == null || weeks > 0, 'weeks must be positive');
  final firstDay = DateTime.utc(startDate.year, startDate.month, startDate.day);
  final ordered = [...classes]
    ..sort((a, b) => a.day != b.day ? a.day - b.day : a.start - b.start);

  // Detect any collisions among ASCII keys whose separators fold to `-`, and
  // append a deterministic hash only when colliding so normal keys keep
  // stable UIDs across re-exports.
  final baseCounts = <String, int>{};
  for (final c in ordered) {
    final id = _uid(c.key);
    baseCounts[id] = (baseCounts[id] ?? 0) + 1;
  }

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
      ..._event(
        c,
        firstDay,
        stamp.toUtc(),
        weeks,
        describe?.call(c),
        _resolvedUid(c.key, baseCounts),
      ),
    'END:VCALENDAR',
  ];
  return '${lines.map(_fold).join(_crlf)}$_crlf';
}

String _resolvedUid(String key, Map<String, int> baseCounts) {
  final id = _uid(key);
  return (baseCounts[id] ?? 0) > 1 ? '$id-${_fnv1aHex(key)}' : id;
}

List<String> _event(
  ClassEntry c,
  DateTime firstDay,
  DateTime stamp,
  int? weeks,
  String? description,
  String uid,
) {
  final day = firstDay.add(Duration(days: (c.day - firstDay.weekday) % 7));
  final room = c.room;
  return [
    'BEGIN:VEVENT',
    'UID:$uid@thebluepocket.app',
    'DTSTAMP:${_utc(stamp)}',
    'DTSTART;TZID=$_tzid:${_local(day, c.start)}',
    'DTEND;TZID=$_tzid:${_local(day, c.end)}',
    'RRULE:FREQ=WEEKLY;BYDAY=${_weekdayCodes[c.day - 1]}'
        '${weeks == null ? '' : ';COUNT=$weeks'}',
    'SUMMARY:${_escape(c.name)}',
    if (room != null && room.isNotEmpty) 'LOCATION:${_escape(room)}',
    if (description != null && description.isNotEmpty)
      'DESCRIPTION:${_escape(description)}',
    'END:VEVENT',
  ];
}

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

final _safeUidKey = RegExp(r'^[A-Za-z0-9._|+ /-]+$');
final _c0Controls = RegExp(r'[\x00-\x08\x0B\x0C\x0E-\x1F\x7F]');

/// A class key as a UID: only characters every calendar app accepts.
/// Standard ASCII keys keep their exact existing UID (avoiding duplicate events
/// when re-exporting); keys with non-ASCII or unusual characters get a
/// deterministic FNV-1a suffix so distinct keys never collide.
String _uid(String key) {
  final base = key.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '-');
  if (_safeUidKey.hasMatch(key)) return base;
  return '$base-${_fnv1aHex(key)}';
}

String _fnv1aHex(String value) {
  var hash = 0x811c9dc5;
  for (final byte in utf8.encode(value)) {
    hash ^= byte;
    hash = (hash * 0x01000193) & 0xffffffff;
  }
  return hash.toRadixString(16).padLeft(8, '0');
}

/// TEXT values: backslash, semicolon, comma and line breaks (including bare
/// `\r`) are escaped, and disallowed C0 control characters are stripped.
String _escape(String value) => value
    .replaceAll(r'\', r'\\')
    .replaceAll(';', r'\;')
    .replaceAll(',', r'\,')
    .replaceAll('\r\n', '\n')
    .replaceAll('\r', '\n')
    .replaceAll(_c0Controls, '')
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
