import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import 'package:the_blue_pocket/features/timetable/calendar_export.dart';
import 'package:the_blue_pocket/features/timetable/data/timetable_models.dart';

ClassEntry _class(
  String key, {
  int day = 1,
  int start = 480,
  int end = 590,
  String name = 'Circuits',
  String? room = 'DK 3',
}) => ClassEntry(
  key: key,
  day: day,
  start: start,
  end: end,
  code: 'EEE',
  name: name,
  kind: ClassKind.lecture,
  tag: 'LECTURE',
  room: room,
);

// Wednesday 16 Dec 2026.
final _start = DateTime.utc(2026, 12, 16);
final _stamp = DateTime.utc(2026, 12, 16, 8, 30, 5);

String _build(
  List<ClassEntry> classes, {
  int? weeks,
  DateTime? until,
  String? Function(ClassEntry)? describe,
}) => buildTimetableCalendar(
  classes: classes,
  name: 'My timetable',
  startDate: _start,
  stamp: _stamp,
  weeks: weeks,
  until: until,
  describe: describe,
);

/// The logical lines, with folded lines joined again.
List<String> _unfold(String ics) =>
    ics.replaceAll('\r\n ', '').split('\r\n')..removeLast();

void main() {
  test('is a complete calendar with CRLF line ends only', () {
    final ics = _build([_class('A|1|480')]);

    expect(ics.startsWith('BEGIN:VCALENDAR\r\n'), isTrue);
    expect(ics.endsWith('END:VCALENDAR\r\n'), isTrue);
    expect(ics.replaceAll('\r\n', '').contains('\n'), isFalse);
    expect(ics.contains('VERSION:2.0'), isTrue);
    expect(ics.contains('TZID:Asia/Kuala_Lumpur'), isTrue);
  });

  test('an empty timetable is still a valid calendar with no events', () {
    final ics = _build(const []);

    expect(ics.contains('BEGIN:VEVENT'), isFalse);
    expect(ics.endsWith('END:VCALENDAR\r\n'), isTrue);
  });

  test('the first occurrence is the first matching weekday from the start', () {
    final lines = _unfold(
      _build([
        _class('M|1|480', day: 1),
        _class('W|3|480', day: 3),
        _class('F|5|480', day: 5, start: 840, end: 950),
      ]),
    );

    expect(
      lines.contains('DTSTART;TZID=Asia/Kuala_Lumpur:20261221T080000'),
      isTrue,
    ); // Monday after the Wednesday start
    expect(
      lines.contains('DTSTART;TZID=Asia/Kuala_Lumpur:20261216T080000'),
      isTrue,
    ); // the start day itself
    expect(
      lines.contains('DTSTART;TZID=Asia/Kuala_Lumpur:20261218T140000'),
      isTrue,
    );
    expect(
      lines.contains('DTEND;TZID=Asia/Kuala_Lumpur:20261218T155000'),
      isTrue,
    );
  });

  test('repeats weekly on the class weekday, for the weeks asked', () {
    final lines = _unfold(_build([_class('F|5|480', day: 5)], weeks: 14));

    expect(lines.contains('RRULE:FREQ=WEEKLY;BYDAY=FR;COUNT=14'), isTrue);
  });

  test('repeats with no end when no weeks are given', () {
    final lines = _unfold(_build([_class('S|7|480', day: 7)]));

    expect(lines.contains('RRULE:FREQ=WEEKLY;BYDAY=SU'), isTrue);
  });

  group('until', () {
    // Friday 26 Mar 2027.
    final end = DateTime.utc(2027, 3, 26);

    test('ends the repeat at the end of that campus day, in UTC', () {
      final lines = _unfold(_build([_class('F|5|480', day: 5)], until: end));

      expect(
        lines.contains('RRULE:FREQ=WEEKLY;BYDAY=FR;UNTIL=20270326T155959Z'),
        isTrue,
      );
    });

    test('leaves out a class with no occurrence by then', () {
      final lines = _unfold(
        _build([
          _class('W|3|480', day: 3), // first on Wed 16 Dec
          _class('F|5|480', day: 5),
        ], until: DateTime.utc(2026, 12, 17)),
      );

      expect(lines.where((l) => l.startsWith('BEGIN:VEVENT')).length, 1);
      expect(lines.any((l) => l.contains('BYDAY=FR')), isFalse);
    });

    test('keeps a class whose first day is the last day', () {
      final lines = _unfold(
        _build([_class('W|3|480', day: 3)], until: DateTime.utc(2026, 12, 16)),
      );

      expect(lines.any((l) => l.startsWith('BEGIN:VEVENT')), isTrue);
    });
  });

  test('a class ending at midnight ends on the next day', () {
    final lines = _unfold(
      _build([_class('N|3|1320', day: 3, start: 1320, end: 1440)]),
    );

    expect(
      lines.contains('DTEND;TZID=Asia/Kuala_Lumpur:20261217T000000'),
      isTrue,
    );
  });

  test('stamps the file in UTC', () {
    final lines = _unfold(_build([_class('A|1|480')]));

    expect(lines.contains('DTSTAMP:20261216T083005Z'), isTrue);
  });

  test('a class keeps the same UID however often the file is made', () {
    final first = _unfold(_build([_class('EEE 101|1|480')]));
    final second = _unfold(_build([_class('EEE 101|1|480')]));

    expect(first.contains('UID:EEE-101-1-480@thebluepocket.app'), isTrue);
    expect(second.contains('UID:EEE-101-1-480@thebluepocket.app'), isTrue);
  });

  test('escapes commas, semicolons, backslashes and line breaks', () {
    final lines = _unfold(
      _build([
        _class('A|1|480', name: r'Maths, part 2; a\b', room: 'DK 3\nL2'),
      ]),
    );

    expect(lines.contains(r'SUMMARY:Maths\, part 2\; a\\b'), isTrue);
    expect(lines.contains(r'LOCATION:DK 3\nL2'), isTrue);
  });

  test('leaves out the location when there is no room', () {
    final noRoom = _unfold(_build([_class('A|1|480', room: null)]));
    final blank = _unfold(_build([_class('B|1|480', room: '')]));

    expect(noRoom.any((l) => l.startsWith('LOCATION')), isFalse);
    expect(blank.any((l) => l.startsWith('LOCATION')), isFalse);
  });

  test('adds a description only when one is given', () {
    final lines = _unfold(
      _build([
        _class('A|1|480'),
        _class('B|2|480', day: 2),
      ], describe: (c) => c.day == 1 ? 'EEE, lecture' : null),
    );

    expect(lines.where((l) => l.startsWith('DESCRIPTION')), [
      r'DESCRIPTION:EEE\, lecture',
    ]);
  });

  test('lists classes in week order', () {
    final lines = _unfold(
      _build([
        _class('B|3|480', day: 3, name: 'Wed'),
        _class('A|1|900', day: 1, start: 900, end: 1000, name: 'Mon late'),
        _class('C|1|480', day: 1, name: 'Mon early'),
      ]),
    );

    expect(lines.where((l) => l.startsWith('SUMMARY')), [
      'SUMMARY:Mon early',
      'SUMMARY:Mon late',
      'SUMMARY:Wed',
    ]);
  });

  group('folding', () {
    final longName = 'Advanced ${'Digital Signal Processing ' * 6}';

    test('no physical line is over 75 octets', () {
      final ics = _build([_class('A|1|480', name: longName)]);

      for (final line in ics.split('\r\n')) {
        expect(utf8.encode(line).length <= 75, isTrue);
      }
    });

    test('a folded line unfolds to the original', () {
      final lines = _unfold(_build([_class('A|1|480', name: longName)]));

      expect(lines.any((l) => l == 'SUMMARY:$longName'), isTrue);
    });

    test('never splits inside a multi-byte character', () {
      final name = '电路与系统' * 12;
      final ics = _build([_class('A|1|480', name: name)]);

      for (final line in ics.split('\r\n')) {
        // Throws on a split character.
        utf8.decode(utf8.encode(line));
        expect(utf8.encode(line).length <= 75, isTrue);
      }
      expect(_unfold(ics).any((l) => l == 'SUMMARY:$name'), isTrue);
    });
  });
}
