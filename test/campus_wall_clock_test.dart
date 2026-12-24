import 'package:flutter_test/flutter_test.dart';

import 'package:the_blue_pocket/shared/campus/time_provider.dart';

/// The Home Screen widget hands native code real epoch instants, so a timetable
/// entry like "08:00" must map to the instant Malaysia's clock reads 08:00,
/// whatever timezone the phone is set to.
void main() {
  group('campusWallClockToInstant', () {
    test('08:00 on campus is 00:00 UTC the same day', () {
      final campusDay = toCampusTime(DateTime.utc(2026, 12, 4, 3, 0)); // 11:00
      final instant = campusWallClockToInstant(campusDay, 8, 0);
      expect(instant, DateTime.utc(2026, 12, 4, 0, 0));
      expect(instant.isUtc, isTrue);
    });

    test('uses the campus calendar day, not the UTC one', () {
      // 18:00 UTC on 4 Dec is already 02:00 on 5 Dec in Malaysia.
      final campusDay = toCampusTime(DateTime.utc(2026, 12, 4, 18, 0));
      expect(campusDay.day, 5);
      expect(
        campusWallClockToInstant(campusDay, 8, 0),
        DateTime.utc(2026, 12, 5, 0, 0),
      );
    });

    test('minutes past 59 roll over, as the Jumaat break offsets need', () {
      final campusDay = toCampusTime(DateTime.utc(2026, 12, 4, 3, 0));
      // 750 minutes after midnight is 12:30 campus time, i.e. 04:30 UTC.
      expect(
        campusWallClockToInstant(campusDay, 0, 750),
        DateTime.utc(2026, 12, 4, 4, 30),
      );
    });

    test('round-trips with toCampusTime', () {
      final campusDay = toCampusTime(DateTime.utc(2026, 12, 4, 3, 0));
      final back = toCampusTime(campusWallClockToInstant(campusDay, 14, 15));
      expect((back.hour, back.minute), (14, 15));
      expect(back.day, campusDay.day);
    });
  });
}
