import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:the_blue_pocket/features/transit/services/bus_widget_service.dart';

void main() {
  final pinnedAt = DateTime(2026, 12, 9, 12);

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('a pin saved before the placement record existed is dropped', () async {
    expect(await BusWidgetService.shouldDropPin(now: pinnedAt), isTrue);
  });

  test('a pin with no widget yet is kept during the grace period', () async {
    await BusWidgetService.markPinned(pinnedAt);
    expect(
      await BusWidgetService.shouldDropPin(
        now: pinnedAt.add(const Duration(hours: 23)),
      ),
      isFalse,
    );
  });

  test('a pin with no widget is dropped after the grace period', () async {
    await BusWidgetService.markPinned(pinnedAt);
    expect(
      await BusWidgetService.shouldDropPin(
        now: pinnedAt.add(const Duration(hours: 25)),
      ),
      isTrue,
    );
  });

  test(
    'a widget seen before and since removed drops the pin at once',
    () async {
      await BusWidgetService.markPinned(pinnedAt);
      await BusWidgetService.markPlaced();
      expect(await BusWidgetService.shouldDropPin(now: pinnedAt), isTrue);
    },
  );

  test('unpinning clears the placement record', () async {
    await BusWidgetService.markPinned(pinnedAt);
    await BusWidgetService.markPlaced();
    await BusWidgetService.clearPlacementRecord();
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.containsKey(BusWidgetService.prefsPlacedSeenKey), isFalse);
    expect(prefs.containsKey(BusWidgetService.prefsPinnedAtKey), isFalse);
  });

  test('re-pinning resets a prior placed-seen flag', () async {
    await BusWidgetService.markPinned(pinnedAt);
    await BusWidgetService.markPlaced();
    expect(await BusWidgetService.shouldDropPin(now: pinnedAt), isTrue);

    await BusWidgetService.markPinned(pinnedAt.add(const Duration(seconds: 5)));
    expect(
      await BusWidgetService.shouldDropPin(
        now: pinnedAt.add(const Duration(minutes: 1)),
      ),
      isFalse,
    );
  });
}
