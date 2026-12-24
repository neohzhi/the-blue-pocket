import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:the_blue_pocket/features/transit/data/route_registry.dart';
import 'package:the_blue_pocket/shared/campus/time_provider.dart';

// NOTE: replace `the_blue_pocket` with the `name:` in your pubspec.yaml.

TimeOfDay _t(int h, int m) => TimeOfDay(hour: h, minute: m);

void main() {
  group('bracketingDepartures', () {
    final schedule = [_t(7, 30), _t(8, 0), _t(8, 30), _t(17, 0)];

    test('before the first bus: no last, next is the first', () {
      final (last, next) = bracketingDepartures(schedule, _t(6, 0));
      expect(last, isNull);
      expect(next, _t(7, 30));
    });

    test('exactly at a departure counts as that bus having left', () {
      final (last, next) = bracketingDepartures(schedule, _t(8, 0));
      expect(last, _t(8, 0));
      expect(next, _t(8, 30));
    });

    test('between buses', () {
      final (last, next) = bracketingDepartures(schedule, _t(12, 10));
      expect(last, _t(8, 30));
      expect(next, _t(17, 0));
    });

    test('after the last bus: no next', () {
      final (last, next) = bracketingDepartures(schedule, _t(23, 59));
      expect(last, _t(17, 0));
      expect(next, isNull);
    });

    test('empty schedule', () {
      final (last, next) = bracketingDepartures(const [], _t(10, 0));
      expect(last, isNull);
      expect(next, isNull);
    });
  });

  group('hasRouteStopPassed', () {
    test('not passed before the bus departs', () {
      expect(hasRouteStopPassed(_t(8, 0), 0, _t(7, 59)), isFalse);
    });

    test('first stop (offset 0) passes at departure', () {
      expect(hasRouteStopPassed(_t(8, 0), 0, _t(8, 0)), isTrue);
    });

    test('stop is reached exactly at its offset', () {
      expect(hasRouteStopPassed(_t(8, 0), 5, _t(8, 4)), isFalse);
      expect(hasRouteStopPassed(_t(8, 0), 5, _t(8, 5)), isTrue);
    });
  });

  group('time helpers', () {
    test('addMinutesToTimeOfDay wraps past midnight', () {
      expect(addMinutesToTimeOfDay(_t(23, 50), 20), _t(0, 10));
    });

    test('addMinutesToTimeOfDay handles negative offsets', () {
      expect(addMinutesToTimeOfDay(_t(0, 10), -20), _t(23, 50));
    });

    test('minutesToTimeOfDay round-trips', () {
      for (final m in [0, 59, 60, 725, 1439]) {
        expect(timeOfDayToMinutes(minutesToTimeOfDay(m)), m);
      }
    });

    test('formatTimeOfDay12h', () {
      expect(formatTimeOfDay12h(_t(0, 5)), '12:05 AM');
      expect(formatTimeOfDay12h(_t(12, 0)), '12:00 PM');
      expect(formatTimeOfDay12h(_t(13, 5)), '1:05 PM');
    });
  });

  group('toCampusTime', () {
    test('maps UTC to Malaysia wall-clock time (UTC+8)', () {
      final campus = toCampusTime(DateTime.utc(2026, 10, 7, 20, 30));
      expect(campus.year, 2026);
      expect(campus.month, 10);
      expect(campus.day, 8); // rolls over to the next day
      expect(campus.hour, 4);
      expect(campus.minute, 30);
      expect(campus.weekday, DateTime.thursday);
    });
  });

  group('interval schedules', () {
    // A Friday and a Wednesday in 2026.
    final friday = DateTime(2026, 10, 9, 10);
    final wednesday = DateTime(2026, 10, 7, 10);
    const everyDay = {
      DateTime.monday,
      DateTime.tuesday,
      DateTime.wednesday,
      DateTime.thursday,
      DateTime.friday,
    };

    test('Friday break removes departures inside the window', () {
      final schedule = timetable([
        DepartureRule(
          everyDay,
          intervalTimes(startMin: 7 * 60, endMin: 18 * 60, interval: 30),
        ),
      ], pauseOnFriday: true)(friday);
      expect(schedule, isNotEmpty);
      for (final dep in schedule) {
        final m = timeOfDayToMinutes(dep);
        expect(
          m >= jumaatBreakStartMin && m < jumaatBreakEndMin,
          isFalse,
          reason: 'departure $dep falls inside the Jumaat break',
        );
      }
    });

    test('non-Friday keeps every interval', () {
      final times = intervalTimes(
        startMin: 7 * 60,
        endMin: 8 * 60,
        interval: 30,
      );
      expect(times, [_t(7, 0), _t(7, 30), _t(8, 0)]);

      final weekday = timetable([
        DepartureRule(everyDay, times),
      ], pauseOnFriday: true)(wednesday);
      expect(weekday, times);
    });
  });

  group('route data', () {
    // A Wednesday and a Friday in 2026.
    final wednesday = DateTime(2026, 10, 7, 10);
    final friday = DateTime(2026, 10, 9, 10);

    test('every route has unique id', () {
      final ids = allRoutes.map((r) => r.id).toList();
      expect(ids.toSet().length, ids.length);
    });

    test('schedules are sorted (required by bracketingDepartures)', () {
      for (final route in allRoutes) {
        for (final day in [wednesday, friday]) {
          final schedule = route.getSchedule(day);
          for (var i = 1; i < schedule.length; i++) {
            expect(
              timeOfDayToMinutes(schedule[i]) >=
                  timeOfDayToMinutes(schedule[i - 1]),
              isTrue,
              reason: '${route.id} schedule is not sorted on $day',
            );
          }
        }
      }
    });

    test('returnRouteId always points at an existing route', () {
      final ids = allRoutes.map((r) => r.id).toSet();
      for (final route in allRoutes) {
        if (route.returnRouteId != null) {
          expect(
            ids.contains(route.returnRouteId),
            isTrue,
            reason: '${route.id} -> ${route.returnRouteId}',
          );
        }
      }
    });
  });

  group('midnight carryover (resolveScheduleState)', () {
    final uniciti = allRoutes.firstWhere((r) => r.id == 'pauh_putra_uniciti');
    final wangUlu = allRoutes.firstWhere((r) => r.id == 'pauh_putra_wangulu');

    test('23:00 -> 00:20 stays active on Saturday early morning then ends', () {
      // 2026-12-12 is Saturday (follows Friday 23:00 departure).
      final active = resolveScheduleState(
        uniciti,
        DateTime(2026, 12, 12, 0, 5),
      );
      expect(active.hasTodayService, isFalse);
      expect(active.isCarryover, isTrue);
      expect(active.lastBus, DateTime(2026, 12, 11, 23, 0));
      expect(active.lastBusCompleted, isFalse);
      expect(active.nextBus, isNull);

      final done = resolveScheduleState(uniciti, DateTime(2026, 12, 12, 0, 20));
      expect(done.hasTodayService, isFalse);
      expect(done.isCarryover, isFalse);
      expect(done.lastBus, isNull);
      expect(done.lastBusCompleted, isFalse);
      expect(done.nextBus, isNull);
    });

    test(
      'Tuesday 00:20 completes Monday carryover and exposes Tuesday first bus',
      () {
        // 2026-12-08 is Tuesday.
        final state = resolveScheduleState(
          uniciti,
          DateTime(2026, 12, 8, 0, 20),
        );
        expect(state.hasTodayService, isTrue);
        expect(state.isCarryover, isFalse);
        expect(state.lastBus, isNull);
        expect(state.nextBus, DateTime(2026, 12, 8, 12, 30));
      },
    );

    test(
      'exact 00:00 arrival is included in carryover and completes at 00:00',
      () {
        final beforeMidnight = resolveScheduleState(
          wangUlu,
          DateTime(2026, 12, 11, 23, 59),
        );
        expect(beforeMidnight.lastBusCompleted, isFalse);

        final atMidnight = resolveScheduleState(
          wangUlu,
          DateTime(2026, 12, 12, 0, 0),
        );
        expect(atMidnight.carryoverDepartures, [DateTime(2026, 12, 11, 23, 0)]);
        expect(atMidnight.lastBus, isNull);
        expect(atMidnight.lastBusCompleted, isFalse);
      },
    );

    test('hasDepartureStopPassed handles midnight wraparound', () {
      final dep = DateTime(2026, 12, 11, 23, 0);
      expect(
        hasDepartureStopPassed(dep, 80, DateTime(2026, 12, 12, 0, 19)),
        isFalse,
      );
      expect(
        hasDepartureStopPassed(dep, 80, DateTime(2026, 12, 12, 0, 20)),
        isTrue,
      );
    });
  });
}
