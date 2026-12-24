import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:the_blue_pocket/features/transit/data/route_registry.dart';
import 'package:the_blue_pocket/features/transit/providers/transit_selection_provider.dart';

// NOTE: replace `the_blue_pocket` with the `name:` in your pubspec.yaml.

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<ProviderContainer> freshContainer() async {
    final c = ProviderContainer();
    addTearDown(c.dispose);
    await c.read(transitSelectionProvider.notifier).load();
    return c;
  }

  test('defaults to Pauh Putra with no route when nothing is saved', () async {
    SharedPreferences.setMockInitialValues({});
    final c = await freshContainer();

    expect(c.read(transitSelectionProvider).zone, kDefaultTransitZone);
    expect(c.read(transitSelectionProvider).routeId, isNull);
  });

  test('selection survives an app restart', () async {
    SharedPreferences.setMockInitialValues({});
    final first = await freshContainer();
    final route = allRoutes.firstWhere((r) => r.hub == 'Kangar');

    first
        .read(transitSelectionProvider.notifier)
        .select(zone: 'Kangar', routeId: route.id);
    // Let the fire-and-forget persist finish.
    await Future<void>.delayed(Duration.zero);

    // "Restart": a brand new container reading the same storage.
    final second = await freshContainer();
    expect(second.read(transitSelectionProvider).zone, 'Kangar');
    expect(second.read(transitSelectionProvider).routeId, route.id);
  });

  test(
    'unknown saved route id clears the route while keeping the zone',
    () async {
      SharedPreferences.setMockInitialValues({
        'transit_selected_zone': 'Kangar',
        'transit_selected_route_id': 'route_that_no_longer_exists',
      });
      final c = await freshContainer();

      expect(c.read(transitSelectionProvider).zone, 'Kangar');
      expect(c.read(transitSelectionProvider).routeId, isNull);
    },
  );

  test('unknown saved zone is ignored', () async {
    SharedPreferences.setMockInitialValues({
      'transit_selected_zone': 'Atlantis',
    });
    final c = await freshContainer();

    expect(c.read(transitSelectionProvider).zone, kDefaultTransitZone);
  });

  test('switching zone clears the route', () async {
    SharedPreferences.setMockInitialValues({});
    final c = await freshContainer();
    final notifier = c.read(transitSelectionProvider.notifier);

    notifier.select(zone: 'Kangar', routeId: allRoutes.first.id);
    notifier.selectZone('Uniciti');

    expect(c.read(transitSelectionProvider).zone, 'Uniciti');
    expect(c.read(transitSelectionProvider).routeId, isNull);
  });
}
