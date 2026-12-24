import 'package:material_ui/material_ui.dart';

import 'package:the_blue_pocket/core/widgets/glass/option_sheet.dart';
import 'package:the_blue_pocket/features/transit/data/route_registry.dart';
import 'package:the_blue_pocket/features/transit/providers/transit_selection_provider.dart';
import 'package:the_blue_pocket/l10n/locale_provider.dart';

/// Bottom sheet listing every bus route grouped by zone. Resolves to the chosen
/// route id, or null if dismissed.
Future<String?> showRoutePickerSheet(
  BuildContext context, {
  required Translate t,
  required String selectedRouteId,
}) {
  // Zones in the Transit screen's order, then any zone it doesn't list.
  final routesByZone = <String, List<RouteDefinition>>{};
  for (final route in allRoutes) {
    (routesByZone[route.hub] ??= []).add(route);
  }
  final zones = [
    ...kTransitZones,
    ...routesByZone.keys.toSet().difference(kTransitZones.toSet()),
  ];

  return showOptionSheet<String>(
    context,
    selected: selectedRouteId,
    options: [
      for (final zone in zones)
        for (final route in routesByZone[zone] ?? const <RouteDefinition>[])
          SheetOption(
            value: route.id,
            label: t(route.nameKey),
            group: transitZoneLabel(t, zone),
          ),
    ],
  );
}
