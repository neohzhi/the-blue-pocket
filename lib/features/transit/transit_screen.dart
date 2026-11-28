import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:the_blue_pocket/core/widgets/glass/glass_card.dart';
import 'package:the_blue_pocket/core/widgets/glass/glass_overlays.dart';
import 'package:the_blue_pocket/core/widgets/glass/glass_scaffold.dart';
import 'package:the_blue_pocket/features/transit/data/route_registry.dart';
import 'package:the_blue_pocket/features/transit/providers/transit_selection_provider.dart';
import 'package:the_blue_pocket/features/transit/widgets/notice_bar.dart';
import 'package:the_blue_pocket/features/transit/widgets/pin_to_home_button.dart';
import 'package:the_blue_pocket/features/transit/widgets/route_actions.dart';
import 'package:the_blue_pocket/features/transit/widgets/schedule_section.dart';
import 'package:the_blue_pocket/features/transit/widgets/swap_direction_button.dart';
import 'package:the_blue_pocket/features/transit/widgets/zone_selector.dart';
import 'package:the_blue_pocket/l10n/locale_provider.dart';
import 'package:the_blue_pocket/shared/navigation/widget_deeplink_provider.dart';

class TransitScreen extends ConsumerStatefulWidget {
  const TransitScreen({super.key});

  @override
  ConsumerState<TransitScreen> createState() => _TransitScreenState();
}

class _TransitScreenState extends ConsumerState<TransitScreen> {
  String get _selectedZone => ref.read(transitSelectionProvider).zone;
  String? get _selectedRouteId => ref.read(transitSelectionProvider).routeId;

  final Map<String, String> _zoneTranslationKeys = {
    'Pauh Putra': 'campus_pauh_putra',
    'Kangar': 'campus_kangar',
    'Uniciti': 'campus_unicity',
    'Simpang Empat': 'campus_simpang_empat',
    'Others': 'campus_others',
  };

  @override
  void initState() {
    super.initState();
    // The tab is built lazily, so a widget tap that launched the app has
    // already set the pending route before this listener exists.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final pending = ref.read(pendingWidgetRouteProvider.notifier).consume();
      if (pending != null) _selectRouteById(pending);
    });
  }

  List<RouteDefinition> get _filteredRoutes {
    return allRoutes.where((r) => r.hub == _selectedZone).toList();
  }

  RouteDefinition get _currentRoute {
    final available = _filteredRoutes;

    if (available.isEmpty) {
      return RouteDefinition(
        id: 'none',
        nameKey: 'transit_no_services',
        hub: _selectedZone,
        stops: [],
        getSchedule: (DateTime _) => [],
      );
    }

    final selectedId = _selectedRouteId;
    if (selectedId != null) {
      for (final r in available) {
        if (r.id == selectedId) return r;
      }
    }

    return available.first;
  }

  void _showRoutePicker(BuildContext context) {
    final t = ref.read(localeProvider.notifier).t;
    final routes = _filteredRoutes;

    final zoneLabel = _zoneTranslationKeys[_selectedZone] != null
        ? t(_zoneTranslationKeys[_selectedZone]!)
        : _selectedZone;

    showGlassModalBottomSheet(
      context: context,
      maxHeightRatio: 0.65,
      builder: (BuildContext context) {
        final scheme = Theme.of(context).colorScheme;

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  zoneLabel,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: scheme.onSurface,
                  ),
                ),
              ),
            ),
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 4,
                ),
                itemCount: routes.length,
                itemBuilder: (context, index) {
                  final route = routes[index];
                  final isSelected = route.id == _currentRoute.id;

                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: GlassCard(
                      borderRadius: 14,
                      enableBlur: false,
                      padding: EdgeInsets.zero,
                      fillColor: isSelected
                          ? scheme.primary.withValues(alpha: 0.15)
                          : Colors.transparent,
                      showShadow: false,
                      onTap: () {
                        ref
                            .read(transitSelectionProvider.notifier)
                            .selectRoute(route.id);
                        Navigator.pop(context);
                      },
                      child: ListTile(
                        selected: isSelected,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        leading: Icon(
                          Icons.directions_bus_filled_rounded,
                          color: isSelected
                              ? scheme.primary
                              : scheme.onSurfaceVariant,
                        ),
                        title: Text(
                          t(route.nameKey),
                          style: TextStyle(
                            fontWeight: isSelected
                                ? FontWeight.bold
                                : FontWeight.w500,
                            color: isSelected
                                ? scheme.primary
                                : scheme.onSurface,
                          ),
                        ),
                        trailing: isSelected
                            ? Icon(Icons.check_circle, color: scheme.primary)
                            : null,
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 12),
          ],
        );
      },
    );
  }

  void _swapRouteDirection(RouteDefinition currentRoute) {
    final returnId = currentRoute.returnRouteId;
    if (returnId == null) return;

    _selectRouteById(returnId);
  }

  void _selectRouteById(String routeId) {
    final target = allRoutes.where((r) => r.id == routeId).firstOrNull;
    if (target != null) _applyRoute(target);
  }

  void _applyRoute(RouteDefinition target) {
    ref
        .read(transitSelectionProvider.notifier)
        .select(zone: target.hub, routeId: target.id);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<String?>(pendingWidgetRouteProvider, (previous, next) {
      if (next == null) return;

      ref.read(pendingWidgetRouteProvider.notifier).consume();
      _selectRouteById(next);
    });

    ref.watch(transitSelectionProvider);

    final t = ref.watch(translationProvider);
    final activeRoute = _currentRoute;
    final scheme = Theme.of(context).colorScheme;

    final dynamicBottomPadding = MediaQuery.of(context).padding.bottom + 30.0;

    return GlassScaffold(
      appBar: AppBar(
        title: Text(
          t('transit_title'),
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 20),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        bottom: false,
        child: ListView(
          physics: const ClampingScrollPhysics(),
          padding: EdgeInsets.fromLTRB(16, 8, 16, dynamicBottomPadding),
          children: [
            NoticeBar(hasFridayBreak: activeRoute.hasFridayBreak),
            const SizedBox(height: 16),
            ZoneSelector(
              zones: kTransitZones,
              selectedZone: _selectedZone,
              labelFor: (zone) {
                final key = _zoneTranslationKeys[zone];
                return key != null ? t(key) : zone;
              },
              onSelected: (zone) =>
                  ref.read(transitSelectionProvider.notifier).selectZone(zone),
            ),
            const SizedBox(height: 16),
            GlassCard(
              borderRadius: 16,
              onTap: () => _showRoutePicker(context),
              enableBlur: false,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                children: [
                  Icon(
                    Icons.directions_bus_rounded,
                    size: 20,
                    color: scheme.primary,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      t(activeRoute.nameKey),
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                      ),
                    ),
                  ),
                  Icon(
                    Icons.unfold_more_rounded,
                    size: 20,
                    color: scheme.onSurfaceVariant,
                  ),
                ],
              ),
            ),
            if (activeRoute.id != 'none' ||
                activeRoute.returnRouteId != null) ...[
              const SizedBox(height: 8),
              RouteActions(
                pinLabels: [
                  t('widget_pin_button_short'),
                  t('widget_unpin_button_short'),
                  t('widget_pin_awaiting_button_short'),
                ],
                swapLabel: t('transit_swap_direction'),
                pin: activeRoute.id != 'none'
                    ? PinToHomeScreenButton(route: activeRoute)
                    : null,
                swap: activeRoute.returnRouteId != null
                    ? SwapDirectionButton(
                        route: activeRoute,
                        onTap: () => _swapRouteDirection(activeRoute),
                      )
                    : null,
              ),
            ],
            const SizedBox(height: 20),
            ScheduleSection(route: activeRoute),
          ],
        ),
      ),
    );
  }
}
