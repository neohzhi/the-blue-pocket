import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:the_blue_pocket/features/transit/data/route_registry.dart';
import 'package:the_blue_pocket/features/transit/services/bus_widget_service.dart';
import 'package:the_blue_pocket/l10n/l10n.dart';
import 'package:the_blue_pocket/l10n/locale_provider.dart';
import 'package:the_blue_pocket/shared/campus/time_provider.dart';

class PinnedRouteState {
  final String? routeId;

  const PinnedRouteState({this.routeId});
}

/// Persists the pinned route id under the same key
/// [BusWidgetService.refreshFromStorage] reads, so a headless background
/// isolate can find it without this notifier or Riverpod.
class PinnedRouteNotifier extends Notifier<PinnedRouteState> {
  static const _prefsKey = BusWidgetService.prefsRouteIdKey;

  @override
  PinnedRouteState build() => const PinnedRouteState();

  /// Called before runApp. Only reads persisted state; Workmanager scheduling
  /// runs post-frame via [syncPeriodicRefresh] so cold start is not blocked.
  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_prefsKey);
      if (saved != null && allRoutes.any((r) => r.id == saved)) {
        state = PinnedRouteState(routeId: saved);
      } else if (saved != null) {
        // The pinned route no longer exists (timetable update): drop the pin
        // so the background refresh stops targeting it.
        await prefs.remove(_prefsKey);
      }
    } catch (_) {
      // If storage is unavailable, the widget stays unpinned this session.
    }
  }

  /// Re-confirms or cancels the periodic Workmanager refresh post-frame.
  Future<void> syncPeriodicRefresh() async {
    if (state.routeId != null) {
      // Covers a reinstall or app-data clear that left a route pinned with no
      // refresh scheduled. A no-op if it already exists (ExistingWorkPolicy.keep).
      await BusWidgetService.schedulePeriodicRefresh();
    } else {
      await BusWidgetService.cancelPeriodicRefresh();
    }
  }

  Future<void> pin(String routeId) async {
    state = PinnedRouteState(routeId: routeId);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefsKey, routeId);
    } catch (_) {
      // Non-fatal: the pin applies this session but won't survive a restart.
    }
    await BusWidgetService.markPinned(DateTime.now());
    await BusWidgetService.schedulePeriodicRefresh();
  }

  Future<void> unpin() async {
    state = const PinnedRouteState();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_prefsKey);
    } catch (_) {}
    await BusWidgetService.clearPlacementRecord();
    await BusWidgetService.cancelPeriodicRefresh();
  }
}

final pinnedRouteProvider =
    NotifierProvider<PinnedRouteNotifier, PinnedRouteState>(
      PinnedRouteNotifier.new,
    );

/// The pinned [RouteDefinition], or null if none is pinned or the saved id no
/// longer matches a route.
final pinnedRouteDefinitionProvider = Provider<RouteDefinition?>((ref) {
  final pinnedId = ref.watch(pinnedRouteProvider).routeId;
  if (pinnedId == null) return null;
  return allRoutes.where((r) => r.id == pinnedId).firstOrNull;
});

/// Current campus calendar day `(year, month, day)`. Changes only at campus
/// midnight (UTC+8), preventing minute-by-minute widget snapshot pushes.
final campusDayProvider = Provider<(int, int, int)>((ref) {
  return ref.watch(campusTimeProvider.select((t) => (t.year, t.month, t.day)));
});

/// Side-effect-only provider that keeps the native widget in sync with the
/// pinned route. Watch it once near the app root; it pushes a snapshot only
/// when the pinned route, the language, or the campus calendar day changes
/// (native widgets compute per-minute countdowns locally).
final widgetSyncProvider = Provider<void>((ref) {
  void sync() {
    final route = ref.read(pinnedRouteDefinitionProvider);
    final t = ref.read(translationProvider);
    final l10n = ref.read(l10nProvider);

    if (route == null) {
      BusWidgetService.clear(t: t);
      return;
    }

    BusWidgetService.pushSnapshot(
      route: route,
      now: DateTime.now(),
      t: t,
      l10n: l10n,
    );
  }

  ref.listen(pinnedRouteDefinitionProvider, (_, _) => sync());
  ref.listen(translationProvider, (_, _) => sync());
  ref.listen(campusDayProvider, (_, _) {
    if (ref.read(pinnedRouteDefinitionProvider) != null) sync();
  });

  sync();
});
