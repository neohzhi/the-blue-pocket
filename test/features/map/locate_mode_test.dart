import 'package:flutter_test/flutter_test.dart';

import 'package:the_blue_pocket/features/map/locate_mode.dart';
import 'package:the_blue_pocket/features/map/providers/map_view_mode_provider.dart';

void main() {
  group('nextLocateMode', () {
    test('idle -> centered -> following -> centered', () {
      expect(nextLocateMode(LocateMode.idle), LocateMode.centered);
      expect(nextLocateMode(LocateMode.centered), LocateMode.following);
      expect(nextLocateMode(LocateMode.following), LocateMode.centered);
    });

    test('never lands on idle by tapping', () {
      for (final mode in LocateMode.values) {
        expect(nextLocateMode(mode), isNot(LocateMode.idle));
      }
    });
  });

  group('afterCameraMovedAway', () {
    test('every state falls back to idle', () {
      for (final mode in LocateMode.values) {
        expect(afterCameraMovedAway(mode), LocateMode.idle);
      }
    });
  });

  group('MapViewMode', () {
    test('flat has no pitch, tilted uses the 3D pitch', () {
      expect(MapViewMode.flat.pitch, 0.0);
      expect(MapViewMode.tilted.pitch, greaterThan(0.0));
      expect(MapViewMode.flat.isTilted, isFalse);
      expect(MapViewMode.tilted.isTilted, isTrue);
    });
  });
}
