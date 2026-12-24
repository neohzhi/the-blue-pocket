import 'package:flutter_test/flutter_test.dart';

import 'package:the_blue_pocket/features/transit/data/route_registry.dart';
import 'package:the_blue_pocket/features/transit/providers/transit_selection_provider.dart';

/// Zones are plain strings shared by routes, the chips, saved preferences and
/// the route picker. These guard the typo class a compiler would otherwise
/// catch: a route in a zone no chip shows, or a zone with no label.
void main() {
  test('every route belongs to a zone the Transit screen can select', () {
    for (final route in allRoutes) {
      expect(
        kTransitZones,
        contains(route.hub),
        reason: 'Route "${route.id}" has an unknown zone "${route.hub}".',
      );
    }
  });

  test('every selectable zone has a label key and at least one route', () {
    for (final zone in kTransitZones) {
      expect(kTransitZoneLabelKeys, contains(zone));
      expect(
        allRoutes.any((r) => r.hub == zone),
        isTrue,
        reason: 'Zone "$zone" has no routes, so its chip would be empty.',
      );
    }
  });

  test('the default zone is selectable', () {
    expect(kTransitZones, contains(kDefaultTransitZone));
  });

  test('a zone without a label key falls back to its own name', () {
    expect(transitZoneLabel((key, [params]) => '<$key>', 'Nowhere'), 'Nowhere');
    expect(
      transitZoneLabel((key, [params]) => '<$key>', 'Kangar'),
      '<campus_kangar>',
    );
  });
}
