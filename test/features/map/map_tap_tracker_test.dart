import 'package:flutter_test/flutter_test.dart';

import 'package:the_blue_pocket/features/map/map_tap_tracker.dart';

Duration ms(int v) => Duration(milliseconds: v);

void main() {
  group('MapTapTracker', () {
    test('a one-finger release near where it landed is a tap', () {
      final t = MapTapTracker();
      t.down(1, 100, 100, ms(0));
      expect(t.up(1, 103, 104), isTrue);
    });

    test('a release beyond the slop is a drag, not a tap', () {
      final t = MapTapTracker();
      t.down(1, 100, 100, ms(0));
      expect(t.up(1, 100, 125), isFalse);
    });

    test('the slop is a distance, not a per-axis box', () {
      final t = MapTapTracker(slop: 10);
      t.down(1, 0, 0, ms(0));
      // 8 + 8 per axis is ~11.3 px away, so it is outside a 10 px slop.
      expect(t.up(1, 8, 8), isFalse);
    });

    test('a two-finger tap (zoom out) never counts, for either finger', () {
      final t = MapTapTracker();
      t.down(1, 100, 100, ms(0));
      t.down(2, 180, 100, ms(10));
      expect(t.up(1, 100, 100), isFalse);
      expect(t.up(2, 180, 100), isFalse);
    });

    test('a pinch that barely moves one finger never counts', () {
      final t = MapTapTracker();
      t.down(1, 100, 100, ms(0));
      t.down(2, 200, 100, ms(10));
      t.move(2, ms(200));
      expect(t.up(2, 200, 101), isFalse);
      expect(t.up(1, 101, 100), isFalse);
    });

    test('a normal tap works again after a multi-touch gesture ends', () {
      final t = MapTapTracker();
      t.down(1, 100, 100, ms(0));
      t.down(2, 180, 100, ms(10));
      t.up(1, 100, 100);
      t.up(2, 180, 100);

      t.down(3, 50, 50, ms(500));
      expect(t.up(3, 50, 50), isTrue);
    });

    test('a cancelled gesture is not a tap and does not stick', () {
      final t = MapTapTracker();
      t.down(1, 100, 100, ms(0));
      t.down(2, 180, 100, ms(10));
      t.cancel(1);
      t.cancel(2);

      t.down(3, 10, 10, ms(300));
      expect(t.up(3, 10, 10), isTrue);
    });

    test('a finger whose up event was lost does not block taps forever', () {
      final t = MapTapTracker(staleAfter: ms(1000));
      t.down(1, 100, 100, ms(0)); // up for pointer 1 never arrives
      t.down(2, 40, 40, ms(5000));
      expect(t.up(2, 40, 40), isTrue);
    });

    test('a releasing pointer that was never tracked is not a tap', () {
      final t = MapTapTracker();
      expect(t.up(9, 0, 0), isFalse);
    });
  });
}
