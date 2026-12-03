import 'package:material_ui/material_ui.dart';

import 'package:the_blue_pocket/core/widgets/glass/glass_card.dart';
import 'package:the_blue_pocket/core/widgets/glass/glass_overlays.dart';
import 'package:the_blue_pocket/features/transit/data/route_registry.dart';
import 'package:the_blue_pocket/features/transit/providers/transit_selection_provider.dart';
import 'package:the_blue_pocket/l10n/locale_provider.dart';

sealed class _PickerItem {
  const _PickerItem();
}

final class _ZoneHeaderItem extends _PickerItem {
  final String zone;
  const _ZoneHeaderItem(this.zone);
}

final class _RouteItem extends _PickerItem {
  final RouteDefinition route;
  const _RouteItem(this.route);
}

const Map<String, String> _zoneKeys = {
  'Pauh Putra': 'campus_pauh_putra',
  'Kangar': 'campus_kangar',
  'Uniciti': 'campus_unicity',
  'Simpang Empat': 'campus_simpang_empat',
  'Others': 'campus_others',
};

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
  final items = <_PickerItem>[
    for (final zone in zones)
      if (routesByZone[zone] case final routes?) ...[
        _ZoneHeaderItem(zone),
        for (final route in routes) _RouteItem(route),
      ],
  ];

  return showGlassModalBottomSheet<String>(
    context: context,
    maxHeightRatio: 0.75,
    builder: (sheetContext) {
      final scheme = Theme.of(sheetContext).colorScheme;

      Widget header(String zone) => Padding(
        padding: const EdgeInsets.fromLTRB(8, 14, 8, 6),
        child: Semantics(
          header: true,
          child: Text(
            _zoneKeys[zone] != null ? t(_zoneKeys[zone]!) : zone,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.5,
              color: scheme.primary,
            ),
          ),
        ),
      );

      Widget tile(RouteDefinition route) {
        final selected = route.id == selectedRouteId;
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: GlassCard(
            borderRadius: 14,
            enableBlur: false,
            showShadow: false,
            padding: EdgeInsets.zero,
            fillColor: selected
                ? scheme.primary.withValues(alpha: 0.15)
                : Colors.transparent,
            onTap: () => Navigator.of(sheetContext).pop(route.id),
            semanticLabel: t(route.nameKey),
            semanticSelected: selected,
            child: ListTile(
              selected: selected,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              leading: Icon(
                Icons.directions_bus_filled_rounded,
                color: selected ? scheme.primary : scheme.onSurfaceVariant,
              ),
              title: Text(
                t(route.nameKey),
                style: TextStyle(
                  fontWeight: selected ? FontWeight.bold : FontWeight.w500,
                  color: selected ? scheme.primary : scheme.onSurface,
                ),
              ),
              trailing: selected
                  ? Icon(Icons.check_circle, color: scheme.primary)
                  : null,
            ),
          ),
        );
      }

      return ListView.builder(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        itemCount: items.length,
        itemBuilder: (context, index) => switch (items[index]) {
          _ZoneHeaderItem(:final zone) => header(zone),
          _RouteItem(:final route) => tile(route),
        },
      );
    },
  );
}
