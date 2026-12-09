import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:the_blue_pocket/features/transit/data/route_registry.dart';
import 'package:the_blue_pocket/features/transit/services/bus_widget_service.dart';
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

  /// Called before runApp.
  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_prefsKey);
      if (saved != null && allRoutes.any((r) => r.id == saved)) {
        state = PinnedRouteState(routeId: saved);
        // Re-confirms the periodic task on every cold start, covering a
        // reinstall or app-data clear that left a route pinned with no refresh
        // scheduled. A no-op if it already exists (ExistingWorkPolicy.keep).
        await BusWidgetService.schedulePeriodicRefresh();
      } else if (saved != null) {
        // The pinned route no longer exists (timetable update): drop the pin
        // so the background refresh stops targeting it.
        await prefs.remove(_prefsKey);
        await BusWidgetService.cancelPeriodicRefresh();
      }
    } catch (_) {
      // If storage is unavailable, the widget stays unpinned this session.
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

/// Side-effect-only provider that keeps the native widget in sync with the
/// pinned route. Watch it once near the app root (`RootShell`); it pushes a
/// snapshot when the pinned route, the clock (every minute via
/// [currentTimeProvider]) or the language changes.
///
/// It reacts through `ref.listen`, so the provider body runs once and the
/// platform-channel work happens in listener callbacks, not in a build that
/// Riverpod may re-run for any dependency change.
final widgetSyncProvider = Provider<void>((ref) {
  void sync() {
    final route = ref.read(pinnedRouteDefinitionProvider);
    final t = ref.read(translationProvider);

    if (route == null) {
      BusWidgetService.clear(t: t);
      return;
    }

    final now = ref.read(currentTimeProvider).asData?.value ?? DateTime.now();
    BusWidgetService.pushSnapshot(route: route, now: now, t: t);
  }

  ref.listen(pinnedRouteDefinitionProvider, (_, _) => sync());
  ref.listen(translationProvider, (_, _) => sync());
  // The clock only matters while something is pinned; with nothing pinned
  // there is no snapshot to refresh, so a tick must not re-clear the widget.
  ref.listen(currentTimeProvider, (_, _) {
    if (ref.read(pinnedRouteDefinitionProvider) != null) sync();
  });

  sync();
});
