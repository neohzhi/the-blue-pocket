import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:the_blue_pocket/core/widgets/glass/glass_card.dart';
import 'package:the_blue_pocket/core/widgets/glass/option_sheet.dart';
import 'package:the_blue_pocket/core/widgets/glass/glass_scaffold.dart';
import 'package:the_blue_pocket/features/transit/data/route_registry.dart';
import 'package:the_blue_pocket/features/transit/providers/transit_selection_provider.dart';
import 'package:the_blue_pocket/features/transit/widgets/notice_bar.dart';
import 'package:the_blue_pocket/features/transit/widgets/pin_to_home_button.dart';
import 'package:the_blue_pocket/features/transit/widgets/route_actions.dart';
import 'package:the_blue_pocket/features/transit/widgets/schedule_section.dart';
import 'package:the_blue_pocket/features/transit/widgets/swap_direction_button.dart';
import 'package:the_blue_pocket/features/transit/widgets/zone_selector.dart';
import 'package:the_blue_pocket/l10n/l10n.dart';
import 'package:the_blue_pocket/l10n/locale_provider.dart';
import 'package:the_blue_pocket/shared/navigation/widget_deeplink_provider.dart';

String _noServicesRouteName(AppLocalizations l10n) => l10n.transit_no_services;

class TransitScreen extends ConsumerStatefulWidget {
  const TransitScreen({super.key});

  @override
  ConsumerState<TransitScreen> createState() => _TransitScreenState();
}

class _TransitScreenState extends ConsumerState<TransitScreen> {
  String get _selectedZone => ref.read(transitSelectionProvider).zone;
  String? get _selectedRouteId => ref.read(transitSelectionProvider).routeId;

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
        name: _noServicesRouteName,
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

  Future<void> _showRoutePicker(BuildContext context) async {
    final l10n = ref.read(l10nProvider);
    final routes = _filteredRoutes;

    final picked = await showOptionSheet<String>(
      context,
      title: transitZoneLabel(l10n, _selectedZone),
      selected: _currentRoute.id,
      options: [
        for (final route in routes)
          SheetOption(value: route.id, label: route.localizedName(l10n)),
      ],
    );
    if (picked == null || !mounted) return;
    ref.read(transitSelectionProvider.notifier).selectRoute(picked);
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
    final l10n = context.l10n;
    final activeRoute = _currentRoute;
    final scheme = Theme.of(context).colorScheme;

    final dynamicBottomPadding = MediaQuery.of(context).padding.bottom + 30.0;

    return GlassScaffold(
      appBar: AppBar(title: Text(t('transit_title')), centerTitle: true),
      body: SafeArea(
        bottom: false,
        child: ListView(
          // Own controller: tabs share one route, so a primary list would
          // share its PrimaryScrollController with the other tabs.
          primary: false,
          physics: const ClampingScrollPhysics(),
          padding: EdgeInsets.fromLTRB(16, 8, 16, dynamicBottomPadding),
          children: [
            NoticeBar(hasFridayBreak: activeRoute.hasFridayBreak),
            const SizedBox(height: 16),
            ZoneSelector(
              zones: kTransitZones,
              selectedZone: _selectedZone,
              labelFor: (zone) => transitZoneLabel(l10n, zone),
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
                      activeRoute.localizedName(l10n),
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
                    ? PinToHomeScreenButton(
                        key: ValueKey(activeRoute.id),
                        route: activeRoute,
                      )
                    : null,
                swap: activeRoute.returnRouteId != null
                    ? SwapDirectionButton(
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
