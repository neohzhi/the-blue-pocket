import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Emits the device time immediately, then at the start of every minute so
/// "next bus" and countdowns flip on the minute.
///
/// Device-local: used by the Home Screen widget sync, since native code
/// compares against the device clock. For the campus timetable use
/// [campusTimeProvider].
final currentTimeProvider = StreamProvider.autoDispose<DateTime>((ref) async* {
  while (true) {
    final now = DateTime.now();
    yield now;

    final msIntoMinute = now.second * 1000 + now.millisecond;
    // +250 ms so we land just after the boundary, never just before it.
    await Future<void>.delayed(
      Duration(milliseconds: 60000 - msIntoMinute + 250),
    );
  }
});

/// Malaysia has no daylight saving time and is fixed at UTC+8.
const Duration kCampusUtcOffset = Duration(hours: 8);

/// Converts any instant to Malaysia wall-clock time, as a plain [DateTime]
/// carrying campus weekday, hour and minute for schedule functions.
DateTime toCampusTime(DateTime instant) {
  final c = instant.toUtc().add(kCampusUtcOffset);
  return DateTime(c.year, c.month, c.day, c.hour, c.minute, c.second);
}

/// The current time on campus (Asia/Kuala_Lumpur), independent of the
/// phone's timezone setting. Use this for timetable logic in the UI.
final campusTimeProvider = Provider.autoDispose<DateTime>((ref) {
  final now = ref.watch(currentTimeProvider).asData?.value ?? DateTime.now();
  return toCampusTime(now);
});
