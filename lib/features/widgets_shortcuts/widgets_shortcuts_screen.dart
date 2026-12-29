import 'dart:async';

import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:the_blue_pocket/core/theme/uni_map_colors.dart';
import 'package:the_blue_pocket/core/widgets/glass/glass_scaffold.dart';
import 'package:the_blue_pocket/core/widgets/grouped_rows.dart';
import 'package:the_blue_pocket/core/widgets/selector_row.dart';
import 'package:the_blue_pocket/features/hub/hub_links.dart';
import 'package:the_blue_pocket/features/hub/portal_shortcut_actions.dart';
import 'package:the_blue_pocket/features/hub/providers/hub_layout_provider.dart';
import 'package:the_blue_pocket/features/hub/providers/portal_shortcuts_provider.dart';
import 'package:the_blue_pocket/features/transit/data/route_registry.dart';
import 'package:the_blue_pocket/features/transit/providers/pinned_route_provider.dart';
import 'package:the_blue_pocket/features/transit/services/bus_widget_service.dart';
import 'package:the_blue_pocket/features/transit/widgets/pin_to_home_button.dart';
import 'package:the_blue_pocket/features/widgets_shortcuts/services/quick_links_widget_service.dart';
import 'package:the_blue_pocket/features/widgets_shortcuts/widgets/how_to_steps.dart';
import 'package:the_blue_pocket/features/widgets_shortcuts/widgets/on_time_updates_note.dart';
import 'package:the_blue_pocket/features/widgets_shortcuts/widgets/portal_shortcut_row.dart';
import 'package:the_blue_pocket/features/widgets_shortcuts/widgets/quick_links_preview.dart';
import 'package:the_blue_pocket/features/widgets_shortcuts/widgets/route_picker_sheet.dart';
import 'package:the_blue_pocket/l10n/l10n.dart';
import 'package:the_blue_pocket/l10n/locale_provider.dart';

/// One place to put the app on the Home Screen: the bus timetable widget (Android and
/// iOS), portal shortcuts (Android) and the Quick Links widget (iOS).
class WidgetsShortcutsScreen extends ConsumerStatefulWidget {
  const WidgetsShortcutsScreen({super.key});

  @override
  ConsumerState<WidgetsShortcutsScreen> createState() =>
      _WidgetsShortcutsScreenState();
}

class _WidgetsShortcutsScreenState extends ConsumerState<WidgetsShortcutsScreen>
    with WidgetsBindingObserver {
  String? _selectedRouteId;
  bool _quickLinksPlaced = false;
  bool _busWidgetPlaced = false;

  bool get _isIOS => !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;
  bool get _isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_refreshPlacement());
    // The user may have removed a shortcut since the app started.
    Future.microtask(() {
      if (mounted) unawaited(ref.read(portalShortcutsProvider.notifier).load());
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(_refreshPlacement());
  }

  Future<void> _refreshPlacement() async {
    if (!_isIOS) return;
    final quickLinksPlaced = await QuickLinksWidgetService.isPlacedOnIOS();
    final busWidgetPlaced = await BusWidgetService.hasPlacedWidget(
      fallbackOnError: false,
    );
    if (!mounted) return;
    if (quickLinksPlaced != _quickLinksPlaced ||
        busWidgetPlaced != _busWidgetPlaced) {
      setState(() {
        _quickLinksPlaced = quickLinksPlaced;
        _busWidgetPlaced = busWidgetPlaced;
      });
    }
  }

  RouteDefinition _selectedRoute(String? pinnedId) {
    final id = _selectedRouteId ?? pinnedId;
    return allRoutes.firstWhere(
      (r) => r.id == id,
      orElse: () => allRoutes.first,
    );
  }

  Future<void> _pickRoute(RouteDefinition current) async {
    final picked = await showRoutePickerSheet(
      context,
      l10n: ref.read(l10nProvider),
      selectedRouteId: current.id,
    );
    if (picked != null && mounted) setState(() => _selectedRouteId = picked);
  }

  @override
  Widget build(BuildContext context) {
    final t = ref.watch(translationProvider);
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final shortcuts = ref.watch(portalShortcutsProvider);
    final pinnedRouteId = ref.watch(pinnedRouteProvider).routeId;
    final route = _selectedRoute(pinnedRouteId);
    // The Hub order the user chose; hidden cards stay listed so they can still be pinned.
    final portals = [
      for (final l in ref.watch(orderedAcademicLinksProvider))
        if (kPinnablePortalLinks.contains(l)) l,
    ];
    final widgetPortals = [
      for (final l in ref.watch(visibleAcademicLinksProvider))
        if (kPinnablePortalLinks.contains(l)) l,
    ];
    final bottom = MediaQuery.of(context).padding.bottom + 30.0;

    return GlassScaffold(
      appBar: AppBar(title: Text(t('ws_title')), centerTitle: true),
      body: SafeArea(
        bottom: false,
        child: ListView(
          physics: const ClampingScrollPhysics(),
          padding: EdgeInsets.fromLTRB(0, 8, 0, bottom),
          children: [
            // ── Bus timetable widget: Android and iOS ───────────────────────
            SettingsSection(
              title: t('ws_bus_header'),
              child: GroupedCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SelectorRow(
                      icon: Icons.directions_bus_filled_rounded,
                      color: UniMapColors.primaryBlue,
                      label: t('ws_bus_route_label'),
                      value: route.localizedName(l10n),
                      onTap: () => _pickRoute(route),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                      child: PinToHomeScreenButton(
                        key: ValueKey(route.id),
                        route: route,
                        longLabel: true,
                      ),
                    ),
                    if (pinnedRouteId != null && _isAndroid)
                      const OnTimeUpdatesNote(),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 28),

            // ── Portals: Android shortcuts / iOS Quick Links widget ─────────
            if (_isAndroid)
              SettingsSection(
                title: t('ws_portals_header'),
                child: GroupedCard(
                  child: !shortcuts.loaded
                      ? const Padding(
                          padding: EdgeInsets.symmetric(vertical: 20),
                          child: Center(
                            child: SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          ),
                        )
                      : shortcuts.supported
                      ? _portalList(l10n, t, shortcuts, portals)
                      : _Description(text: t('ws_portals_unsupported')),
                ),
              ),

            if (_isIOS)
              SettingsSection(
                title: t('ws_quick_header'),
                child: GroupedCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                        child: QuickLinksPreview(links: widgetPortals),
                      ),
                      if (_quickLinksPlaced)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                          child: Row(
                            children: [
                              Icon(
                                Icons.check_circle_rounded,
                                size: 18,
                                color: scheme.primary,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  t('ws_portal_added'),
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w600,
                                    color: scheme.onSurface,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),

            // iOS cannot place widgets for the user. One set of steps covers
            // both widgets and goes away once both are on the Home Screen.
            if (_isIOS && !(_quickLinksPlaced && _busWidgetPlaced)) ...[
              const SizedBox(height: 28),
              GroupedCard(
                child: HowToSteps(
                  title: t('ws_howto_header'),
                  steps: [
                    t('ws_howto_1'),
                    t('ws_howto_2'),
                    t('ws_howto_3'),
                    t('ws_howto_4'),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _portalList(
    AppLocalizations l10n,
    Translate t,
    PortalShortcutsState shortcuts,
    List<PortalLink> portals,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < portals.length; i++) ...[
          if (i > 0) const RowDivider(),
          _row(l10n, t, shortcuts, portals[i]),
        ],
      ],
    );
  }

  Widget _row(
    AppLocalizations l10n,
    Translate t,
    PortalShortcutsState shortcuts,
    PortalLink link,
  ) {
    final state = portalShortcutButtonState(shortcuts, link);
    final title = link.title(l10n);
    final disabledByOther =
        shortcuts.awaiting.isNotEmpty &&
        state != PortalShortcutButtonState.awaiting;

    return PortalShortcutRow(
      icon: link.icon,
      title: title,
      state: state,
      enabled: !disabledByOther,
      addLabel: t('ws_portal_add'),
      addedLabel: t('ws_portal_added'),
      semanticLabel: switch (state) {
        PortalShortcutButtonState.added => t('hub_shortcut_added_state', {
          'title': title,
        }),
        PortalShortcutButtonState.awaiting => t('hub_shortcut_awaiting'),
        _ => t('hub_shortcut_add', {'title': title}),
      },
      onTap: () =>
          requestPortalShortcut(context, ref, link, isMounted: () => mounted),
    );
  }
}

class _Description extends StatelessWidget {
  final String text;

  const _Description({required this.text});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 13.5,
          height: 1.4,
          color: scheme.onSurfaceVariant,
        ),
      ),
    );
  }
}
