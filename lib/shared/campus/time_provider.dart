import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Emits the device time immediately, then at the start of every minute so
/// "next bus" and countdowns flip on the minute. Also emits immediately when
/// the app returns to the foreground so countdowns are never stale after resume.
///
/// This is the device's real clock. The Home Screen widget sync reads it as an
/// *instant* (native code compares epoch milliseconds against the device
/// clock) and converts to campus wall-clock time itself with
/// [toCampusTime] / [campusWallClockToInstant]. For the campus timetable in
/// the UI use [campusTimeProvider].
final currentTimeProvider = StreamProvider.autoDispose<DateTime>((ref) {
  final controller = StreamController<DateTime>();
  Timer? timer;
  AppLifecycleListener? lifecycleListener;

  void emitAndSchedule() {
    if (controller.isClosed) return;
    final now = DateTime.now();
    controller.add(now);

    timer?.cancel();
    final msIntoMinute = now.second * 1000 + now.millisecond;
    // +250 ms so we land just after the boundary, never just before it.
    timer = Timer(
      Duration(milliseconds: 60000 - msIntoMinute + 250),
      emitAndSchedule,
    );
  }

  emitAndSchedule();

  // Guard for pure-Dart ProviderContainer tests where WidgetsBinding may not be initialized.
  try {
    lifecycleListener = AppLifecycleListener(
      onPause: () => timer?.cancel(),
      onHide: () => timer?.cancel(),
      onResume: emitAndSchedule,
    );
  } catch (_) {}

  ref.onDispose(() {
    timer?.cancel();
    lifecycleListener?.dispose();
    controller.close();
  });

  return controller.stream;
});

/// Malaysia has no daylight saving time and is fixed at UTC+8.
const Duration kCampusUtcOffset = Duration(hours: 8);

/// Converts any instant to Malaysia wall-clock time, held in a UTC-typed
/// [DateTime] carrying campus weekday, hour and minute so arithmetic never
/// inherits the device timezone's DST transitions.
DateTime toCampusTime(DateTime instant) {
  final c = instant.toUtc().add(kCampusUtcOffset);
  return DateTime.utc(c.year, c.month, c.day, c.hour, c.minute, c.second);
}

/// The real instant at which the campus wall clock reads [hour]:[minute] on
/// the campus calendar day carried by [campusDay] (a value from
/// [toCampusTime]). Timetable entries are campus wall-clock times, so anything
/// compared against the device's epoch clock must go through this, not through
/// `DateTime(y, m, d, hour, minute)`, which would read them in the phone's own
/// timezone.
DateTime campusWallClockToInstant(DateTime campusDay, int hour, int minute) =>
    DateTime.utc(
      campusDay.year,
      campusDay.month,
      campusDay.day,
      hour,
      minute,
    ).subtract(kCampusUtcOffset);

/// The current time on campus (Asia/Kuala_Lumpur), independent of the
/// phone's timezone setting. Use this for timetable logic in the UI.
final campusTimeProvider = Provider.autoDispose<DateTime>((ref) {
  final now = ref.watch(currentTimeProvider).asData?.value ?? DateTime.now();
  return toCampusTime(now);
});
