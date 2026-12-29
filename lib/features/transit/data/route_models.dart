import 'package:material_ui/material_ui.dart';
import 'package:the_blue_pocket/l10n/l10n.dart';
import 'package:the_blue_pocket/shared/campus/place_id.dart';
import 'package:the_blue_pocket/shared/campus/time_format.dart';

// The time helpers used to live here; other transit code still reaches them
// through this file.
export 'package:the_blue_pocket/shared/campus/time_format.dart';

class RouteStop {
  final PlaceId place;
  final int offsetMinutes;

  const RouteStop(this.place, this.offsetMinutes);

  String localizedName(AppLocalizations l10n) => place.localizedName(l10n);
}

class RouteDefinition {
  final String id;
  final L10nText name;

  /// Zone the route is listed under in the transit screen.
  final String hub;
  final List<RouteStop> stops;
  final List<TimeOfDay> Function(DateTime now) getSchedule;
  final bool hasFridayBreak;
  final String? returnRouteId;

  const RouteDefinition({
    required this.id,
    required this.name,
    required this.hub,
    required this.stops,
    required this.getSchedule,
    this.hasFridayBreak = false,
    this.returnRouteId,
  });

  /// A route driven by a weekly [departures] table. When [hasFridayBreak] is
  /// true, Friday departures inside the Jumaat window are removed
  /// automatically, so the table can be copied straight from the published
  /// timetable.
  RouteDefinition.timetabled({
    required this.id,
    required this.name,
    required this.hub,
    required this.stops,
    required List<DepartureRule> departures,
    this.hasFridayBreak = false,
    this.returnRouteId,
  }) : getSchedule = timetable(departures, pauseOnFriday: hasFridayBreak);

  String localizedName(AppLocalizations l10n) => name(l10n);
}

/// Weekday sets for [DepartureRule] (`DateTime.monday` is 1 ... `sunday` is 7).
const Set<int> kMonToFri = {
  DateTime.monday,
  DateTime.tuesday,
  DateTime.wednesday,
  DateTime.thursday,
  DateTime.friday,
};
const Set<int> kMonToThu = {
  DateTime.monday,
  DateTime.tuesday,
  DateTime.wednesday,
  DateTime.thursday,
};
const Set<int> kSatSun = {DateTime.saturday, DateTime.sunday};
const Set<int> kEveryDay = {
  DateTime.monday,
  DateTime.tuesday,
  DateTime.wednesday,
  DateTime.thursday,
  DateTime.friday,
  DateTime.saturday,
  DateTime.sunday,
};

/// Shorthand for a 24-hour clock time: `hm(19, 30)` is 7:30 PM.
TimeOfDay hm(int hour, int minute) => TimeOfDay(hour: hour, minute: minute);

class DepartureRule {
  final Set<int> days;
  final List<TimeOfDay> times;

  const DepartureRule(this.days, this.times);
}

/// Builds a `getSchedule` callback from weekly [rules]. The result is sorted
/// by time (what [resolveScheduleState] expects) and, if [pauseOnFriday] is
/// set, drops Friday departures that fall inside the Jumaat break.
List<TimeOfDay> Function(DateTime now) timetable(
  List<DepartureRule> rules, {
  bool pauseOnFriday = false,
}) {
  return (DateTime now) {
    final times = <TimeOfDay>[
      for (final rule in rules)
        if (rule.days.contains(now.weekday)) ...rule.times,
    ];
    if (pauseOnFriday && now.weekday == DateTime.friday) {
      times.removeWhere((t) => isDuringJumaatBreak(t));
    }
    times.sort(
      (a, b) => timeOfDayToMinutes(a).compareTo(timeOfDayToMinutes(b)),
    );
    return times;
  };
}

/// The stops of the opposite direction: same stops in reverse order with the
/// offsets mirrored, so the total trip time is unchanged.
List<RouteStop> reverseStops(List<RouteStop> stops) {
  final total = finalStopOffset(stops);
  return [
    for (final stop in stops.reversed)
      RouteStop(stop.place, total - stop.offsetMinutes),
  ];
}

/// Standard Jumaat (Friday) prayer break window: 12:30 PM - 2:30 PM.
const int jumaatBreakStartMin = 12 * 60 + 30;
const int jumaatBreakEndMin = 14 * 60 + 30;

/// Whether [time] falls inside the Jumaat break (end exclusive). Defaults to
/// the standard window; routes with a different published window can override
/// it.
bool isDuringJumaatBreak(
  TimeOfDay time, {
  int breakStartMin = jumaatBreakStartMin,
  int breakEndMin = jumaatBreakEndMin,
}) {
  final minutes = time.hour * 60 + time.minute;
  return minutes >= breakStartMin && minutes < breakEndMin;
}

/// Every departure from [startMin] to [endMin] inclusive (minutes from
/// midnight), [interval] minutes apart. Feed the result to a [DepartureRule]
/// so the weekday set and the Friday Jumaat break are applied by [timetable].
List<TimeOfDay> intervalTimes({
  required int startMin,
  required int endMin,
  required int interval,
}) {
  if (interval <= 0) return const [];
  return [
    for (var m = startMin; m <= endMin; m += interval) minutesToTimeOfDay(m),
  ];
}

/// Formats the Jumaat break window as "12:30 PM – 2:30 PM". Pass [format] for a
/// localized style; the default is the fixed English format the native widget
/// expects.
String formatJumaatBreakWindow({
  int breakStartMin = jumaatBreakStartMin,
  int breakEndMin = jumaatBreakEndMin,
  String Function(TimeOfDay)? format,
}) {
  final f = format ?? formatTimeOfDay12h;
  final start = f(minutesToTimeOfDay(breakStartMin));
  final end = f(minutesToTimeOfDay(breakEndMin));
  return '$start – $end';
}

/// [time] shifted by [minutesToAdd] (may be negative), wrapped to one day.
TimeOfDay addMinutesToTimeOfDay(TimeOfDay time, int minutesToAdd) =>
    minutesToTimeOfDay(timeOfDayToMinutes(time) + minutesToAdd);

/// Offset of a route's final stop in minutes after departure. Uses `max` so it
/// does not depend on the stops being sorted.
int finalStopOffset(List<RouteStop> stops) {
  if (stops.isEmpty) return 0;
  return stops.map((s) => s.offsetMinutes).reduce((a, b) => a > b ? a : b);
}

/// A campus wall-clock [DateTime] (UTC-typed) for [tod] on [campusDay]'s
/// calendar date.
DateTime campusDateAt(DateTime campusDay, TimeOfDay tod) => DateTime.utc(
  campusDay.year,
  campusDay.month,
  campusDay.day,
  tod.hour,
  tod.minute,
);

/// Whether the stop at [offsetMinutes] after [departure] has been reached at
/// [now] (comparing at whole-minute precision across midnight in UTC wall-clock
/// space so device DST transitions cannot shift the result).
bool hasDepartureStopPassed(
  DateTime departure,
  int offsetMinutes,
  DateTime now,
) {
  final depMinute = DateTime.utc(
    departure.year,
    departure.month,
    departure.day,
    departure.hour,
    departure.minute,
  );
  final nowMinute = DateTime.utc(
    now.year,
    now.month,
    now.day,
    now.hour,
    now.minute,
  );
  final stopAt = depMinute.add(Duration(minutes: offsetMinutes));
  return !nowMinute.isBefore(stopAt);
}

/// Schedule state for [route] at campus wall-clock time [campusNow], including
/// any late-night bus from the previous campus day that has not finished yet.
class ResolvedScheduleState {
  final DateTime? lastBus;
  final DateTime? nextBus;
  final bool hasTodayService;
  final bool lastBusCompleted;
  final bool isCarryover;
  final List<DateTime> todayDepartures;
  final List<DateTime> carryoverDepartures;

  const ResolvedScheduleState({
    required this.lastBus,
    required this.nextBus,
    required this.hasTodayService,
    required this.lastBusCompleted,
    required this.isCarryover,
    required this.todayDepartures,
    required this.carryoverDepartures,
  });
}

/// Resolves [route]'s live state at [campusNow], carrying over active
/// overnight trips (e.g. `23:00 → 00:20`) and exact-`00:00` arrivals from the
/// previous campus day without disturbing today's first/last departure logic.
ResolvedScheduleState resolveScheduleState(
  RouteDefinition route,
  DateTime campusNow,
) {
  final tripMinutes = finalStopOffset(route.stops);
  final yesterday = DateTime.utc(
    campusNow.year,
    campusNow.month,
    campusNow.day - 1,
  );
  final yesterdaySchedule = route.getSchedule(yesterday);
  final todaySchedule = route.getSchedule(campusNow);

  final carryoverDepartures = <DateTime>[
    for (final dep in yesterdaySchedule)
      if (timeOfDayToMinutes(dep) + tripMinutes >= 1440)
        campusDateAt(yesterday, dep),
  ];
  final todayDepartures = <DateTime>[
    for (final dep in todaySchedule) campusDateAt(campusNow, dep),
  ];

  final nowMinute = DateTime.utc(
    campusNow.year,
    campusNow.month,
    campusNow.day,
    campusNow.hour,
    campusNow.minute,
  );

  DateTime? todayLast;
  DateTime? todayNext;
  for (final dep in todayDepartures) {
    if (!dep.isAfter(nowMinute)) {
      todayLast = dep;
    } else {
      todayNext ??= dep;
    }
  }

  DateTime? activeCarryover;
  for (final dep in carryoverDepartures) {
    if (!hasDepartureStopPassed(dep, tripMinutes, campusNow)) {
      activeCarryover = dep;
    }
  }

  final lastBus = todayLast ?? activeCarryover;
  final lastBusCompleted =
      lastBus != null &&
      hasDepartureStopPassed(lastBus, tripMinutes, campusNow);

  return ResolvedScheduleState(
    lastBus: lastBus,
    nextBus: todayNext,
    hasTodayService: todayDepartures.isNotEmpty,
    lastBusCompleted: lastBusCompleted,
    isCarryover: todayLast == null && activeCarryover != null,
    todayDepartures: todayDepartures,
    carryoverDepartures: carryoverDepartures,
  );
}
