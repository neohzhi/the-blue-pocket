import 'package:flutter_test/flutter_test.dart';
import 'package:the_blue_pocket/features/timetable/data/timetable_models.dart';
import 'package:the_blue_pocket/features/timetable/timetable_schedule.dart';

ClassEntry _class(int day, int start, int end, [String code = 'A']) =>
    ClassEntry(
      key: '$code|$day|$start',
      day: day,
      start: start,
      end: end,
      code: code,
      name: code,
      kind: ClassKind.lecture,
    );

// 2026-12-07 is a Monday.
DateTime _at(int dayOfMonth, int hour, [int minute = 0]) =>
    DateTime(2026, 12, dayOfMonth, hour, minute);

void main() {
  final classes = [
    _class(1, 600, 720, 'B'), // Mon 10:00-12:00
    _class(1, 480, 590, 'A'), // Mon 08:00-09:50
    _class(3, 540, 650, 'C'), // Wed 09:00-10:50
  ];

  test('classesOnDay sorts by start time', () {
    expect(classesOnDay(classes, 1).map((c) => c.code).toList(), ['A', 'B']);
    expect(classesOnDay(classes, 2), isEmpty);
  });

  group('nextClass', () {
    test('returns the next class of the day', () {
      final next = nextClass(classes, _at(7, 7))!;
      expect(next.entry.code, 'A');
      expect(next.inProgress, isFalse);
      expect(next.day, DateTime.utc(2026, 12, 7));
    });

    test('reports a class under way', () {
      final next = nextClass(classes, _at(7, 8, 30))!;
      expect(next.entry.code, 'A');
      expect(next.inProgress, isTrue);
    });

    test('a class is over from its end minute', () {
      expect(nextClass(classes, _at(7, 9, 50))!.entry.code, 'B');
    });

    test('rolls to the next day with classes', () {
      final next = nextClass(classes, _at(7, 12))!;
      expect(next.entry.code, 'C');
      expect(next.day, DateTime.utc(2026, 12, 9));
    });

    test('wraps over the weekend', () {
      final next = nextClass(classes, _at(11, 18))!; // Friday evening
      expect(next.entry.code, 'A');
      expect(next.day, DateTime.utc(2026, 12, 14));
    });

    test('is null with nothing in reach', () {
      expect(nextClass(const [], _at(7, 8)), isNull);
      expect(
        nextClass([_class(1, 480, 590)], _at(7, 10), lookAheadDays: 3),
        isNull,
      );
    });
  });

  group('pause helpers', () {
    test('a pause is active through its last day only', () {
      final through = DateTime.utc(2026, 12, 9);
      expect(isPausedOn(through, _at(9, 23, 59)), isTrue);
      expect(isPausedOn(through, _at(10, 0)), isFalse);
      expect(isPausedOn(null, _at(9, 8)), isFalse);
    });

    test('dates round-trip through text, and bad text is refused', () {
      final day = DateTime.utc(2026, 1, 5);
      expect(dateKey(day), '2026-01-05');
      expect(parseDateKey('2026-01-05'), day);
      expect(parseDateKey('2026-02-30'), isNull);
      expect(parseDateKey('soon'), isNull);
      expect(parseDateKey(null), isNull);
    });
  });
}
