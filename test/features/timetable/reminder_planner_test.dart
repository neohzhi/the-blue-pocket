import 'package:flutter_test/flutter_test.dart';
import 'package:the_blue_pocket/features/timetable/data/timetable_models.dart';
import 'package:the_blue_pocket/features/timetable/reminder_planner.dart';

ClassEntry _class(int day, int start, [String code = 'A']) => ClassEntry(
  key: '$code|$day|$start',
  day: day,
  start: start,
  end: start + 110,
  code: code,
  name: code,
  kind: ClassKind.lecture,
);

// 2026-12-07 is a Monday.
final _monday8am = DateTime(2026, 12, 7, 8);
const _lead = Duration(minutes: 15);

ReminderPlan _plan(
  List<ClassEntry> classes, {
  DateTime? now,
  int horizon = 14,
  int max = 100,
  DateTime? pausedThrough,
}) => planReminders(
  classes: classes,
  campusNow: now ?? _monday8am,
  lead: _lead,
  horizonDays: horizon,
  maxReminders: max,
  pausedThrough: pausedThrough,
);

void main() {
  test('fires the lead time before each class, nearest first', () {
    final plan = _plan([_class(2, 540), _class(1, 600)], horizon: 7);
    expect(plan.reminders.map((r) => r.entry.key).toList(), [
      'A|1|600',
      'A|2|540',
    ]);
    expect(plan.reminders.first.fireAt, DateTime.utc(2026, 12, 7, 9, 45));
    expect(plan.reminders.first.day, DateTime.utc(2026, 12, 7));
  });

  test('skips reminders already due, including one due right now', () {
    final plan = _plan([_class(1, 480 + 15), _class(1, 480 + 16)], horizon: 7);
    expect(plan.reminders.map((r) => r.entry.start).toList(), [496]);
  });

  test('a weekly class repeats once per week inside the horizon', () {
    final plan = _plan([_class(1, 600)], horizon: 15);
    expect(plan.reminders.map((r) => r.day.day).toList(), [7, 14, 21]);
  });

  test('stops at the budget and asks to refresh where it stopped', () {
    final plan = _plan([
      _class(1, 600),
      _class(2, 600),
      _class(3, 600),
    ], max: 2);
    expect(plan.reminders, hasLength(2));
    expect(plan.refreshAt, plan.reminders.last.fireAt);
  });

  test(
    'without truncation, asks to refresh the evening before the horizon ends',
    () {
      final plan = _plan([_class(1, 600)], horizon: 14);
      expect(plan.refreshAt, DateTime.utc(2026, 12, 20, 20));
    },
  );

  test('an empty plan has nothing to refresh', () {
    final plan = _plan(const []);
    expect(plan.reminders, isEmpty);
    expect(plan.refreshAt, isNull);
  });

  group('pause', () {
    final monday = _class(1, 600);

    test('skips classes on or before the last paused day', () {
      // Paused through Monday 14th: the 7th and 14th are out, the 21st is in.
      final plan = _plan(
        [monday],
        horizon: 15,
        pausedThrough: DateTime.utc(2026, 12, 14),
      );
      expect(plan.reminders.map((r) => r.day.day).toList(), [21]);
    });

    test('a pause that covers everything leaves a nudge for the evening before resume', () {
      final plan = _plan(
        [monday],
        horizon: 14,
        pausedThrough: DateTime.utc(2026, 12, 30),
      );
      expect(plan.reminders, isEmpty);
      expect(plan.refreshAt, DateTime.utc(2026, 12, 30, 20));
    });

    test('midnight wrap-around reminder respects pause and horizon cutoff', () {
      // Tuesday 00:10 class with 15-min lead fires Monday 23:55.
      final earlyTue = _class(2, 10, 'EARLY');
      final paused = _plan(
        [earlyTue],
        now: DateTime(2026, 12, 7, 8),
        horizon: 8,
        pausedThrough: DateTime.utc(2026, 12, 7),
      );
      // Monday Dec 7 is paused, so Monday Dec 7 23:55 is skipped; next Monday Dec 14 23:55 is kept.
      expect(
        paused.reminders.single.fireAt,
        DateTime.utc(2026, 12, 14, 23, 55),
      );

      // Horizon ends Monday Dec 14 00:00 (7 days from Dec 7).
      // Tuesday Dec 15 00:10 fires Monday Dec 14 23:55 -> outside horizon.
      // With horizon=8 (ends Tue Dec 15 00:00), Tue Dec 15 00:10 fires Mon Dec 14 23:55 -> included!
      final included = _plan(
        [earlyTue],
        now: DateTime(2026, 12, 7, 8),
        horizon: 8,
      );
      expect(included.reminders.map((r) => r.fireAt).toList(), [
        DateTime.utc(2026, 12, 7, 23, 55),
        DateTime.utc(2026, 12, 14, 23, 55),
      ]);
    });

    test('a pause that has already ended changes nothing', () {
      final plan = _plan(
        [monday],
        horizon: 7,
        pausedThrough: DateTime.utc(2026, 12, 6),
      );
      expect(plan.reminders, hasLength(1));
    });

    test('no classes means nothing to nudge about', () {
      final plan = _plan(const [], pausedThrough: DateTime.utc(2026, 12, 30));
      expect(plan.refreshAt, isNull);
    });
  });

  test('respects sub-minute nowInstant when a reminder minute has started', () {
    // 08:00:30 should skip an 08:00:00 reminder.
    final plan = _plan(
      [_class(1, 480 + 15), _class(1, 480 + 16)],
      now: DateTime(2026, 12, 7, 8, 0, 30),
      horizon: 7,
    );
    expect(plan.reminders.map((r) => r.entry.start).toList(), [496]);
  });

  test('ids are stable, per day and clear of the reserved id', () {
    final day = DateTime.utc(2026, 12, 7);
    expect(reminderId('A|1|600', day), reminderId('A|1|600', day));
    expect(
      reminderId('A|1|600', day) ==
          reminderId('A|1|600', DateTime.utc(2026, 12, 14)),
      isFalse,
    );
    final id = reminderId('A|1|600', day);
    expect(id >= 2 && id <= 0x7fffffff, isTrue);
  });
}
