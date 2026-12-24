import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The route id from a Home Screen widget tap, waiting for [TransitScreen] to
/// consume it. Set in `main.dart`'s `_handleWidgetLaunch` when the launch URI
/// has a `routeId`, and cleared on read so a later tab switch doesn't re-apply
/// a stale link.
class PendingWidgetRouteNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void set(String? routeId) => state = routeId;

  /// Reads and clears the pending route id in one step, so it's only ever
  /// applied once.
  String? consume() {
    final value = state;
    state = null;
    return value;
  }
}

final pendingWidgetRouteProvider =
    NotifierProvider<PendingWidgetRouteNotifier, String?>(
      PendingWidgetRouteNotifier.new,
    );
