import 'dart:async';

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:flutter/widgets.dart' show AppLifecycleListener;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:the_blue_pocket/features/transit/data/route_models.dart';
import 'package:the_blue_pocket/features/transit/providers/pinned_route_provider.dart';
import 'package:the_blue_pocket/features/transit/services/bus_widget_service.dart';
import 'package:the_blue_pocket/l10n/l10n.dart';
import 'package:the_blue_pocket/l10n/locale_provider.dart';

/// Outcome of a pin request started from [BusWidgetPinNotifier].
enum BusWidgetPinOutcome {
  /// A widget was already placed, so the route was pinned immediately.
  pinnedExisting,

  /// The platform cannot place widgets from inside the app (e.g. iOS).
  manualAdd,

  /// The OS pin prompt was opened and confirmation is now running.
  awaitingConfirmation,

  /// Another pin confirmation is already in progress.
  busy,
}

/// Event emitted when an in-flight widget placement confirmation finishes.
class BusWidgetPinEvent {
  final int id;
  final String routeId;
  final bool placed;

  const BusWidgetPinEvent({
    required this.id,
    required this.routeId,
    required this.placed,
  });
}

/// Platform seam for [BusWidgetPinNotifier], replaceable in unit tests.
class BusWidgetPinPlatform {
  const BusWidgetPinPlatform();

  Future<bool> hasPlacedWidget() =>
      BusWidgetService.hasPlacedWidget(fallbackOnError: false);

  Future<bool> requestPin() => BusWidgetService.requestPin();

  Future<void> pushSnapshot({
    required RouteDefinition route,
    required DateTime now,
    required Translate t,
    required AppLocalizations l10n,
  }) => BusWidgetService.pushSnapshot(route: route, now: now, t: t, l10n: l10n);

  Future<void> clear({required Translate t}) => BusWidgetService.clear(t: t);

  Future<void> markPlaced() => BusWidgetService.markPlaced();
}

final busWidgetPinPlatformProvider = Provider<BusWidgetPinPlatform>(
  (_) => const BusWidgetPinPlatform(),
);

/// App-scoped state for confirming an OS "Add widget" prompt so switching
/// routes or navigating away while awaiting confirmation never drops the pin
/// or leaves a newly placed Android widget stuck showing "No route pinned".
class BusWidgetPinState {
  final String? awaitingRouteId;
  final BusWidgetPinEvent? lastEvent;

  const BusWidgetPinState({this.awaitingRouteId, this.lastEvent});

  bool get isAwaiting => awaitingRouteId != null;
}

class BusWidgetPinNotifier extends Notifier<BusWidgetPinState> {
  @visibleForTesting
  static Duration pollInterval = const Duration(seconds: 1);

  @visibleForTesting
  static Duration lateReportDelay = const Duration(seconds: 1);

  @visibleForTesting
  static Duration giveUpAfter = const Duration(seconds: 30);

  Timer? _pollTimer;
  Timer? _giveUpTimer;
  AppLifecycleListener? _lifecycle;
  bool _checking = false;
  int _sessionToken = 0;
  int _eventSeq = 0;

  BusWidgetPinPlatform get _platform => ref.read(busWidgetPinPlatformProvider);

  @override
  BusWidgetPinState build() {
    try {
      _lifecycle = AppLifecycleListener(onResume: _onResume);
    } catch (_) {
      // Pure-Dart ProviderContainer tests without WidgetsBinding.
    }
    ref.onDispose(() {
      _stopTimers();
      _lifecycle?.dispose();
    });
    return const BusWidgetPinState();
  }

  /// Starts pinning [route]. Pre-writes the snapshot before opening the OS pin
  /// dialog so launchers that jump directly to the Home Screen render the live
  /// route immediately on placement, and rolls back if the prompt is cancelled.
  Future<BusWidgetPinOutcome> startPin(
    RouteDefinition route,
    Translate t,
    AppLocalizations l10n,
  ) async {
    if (state.isAwaiting) return BusWidgetPinOutcome.busy;

    final alreadyPlaced = await _platform.hasPlacedWidget();
    if (!ref.mounted) return BusWidgetPinOutcome.busy;

    if (alreadyPlaced) {
      await ref.read(pinnedRouteProvider.notifier).pin(route.id);
      if (!ref.mounted) return BusWidgetPinOutcome.busy;
      await _platform.markPlaced();
      return BusWidgetPinOutcome.pinnedExisting;
    }

    // Stage the snapshot before requesting OS placement so Android's immediate
    // onUpdate renders the chosen route instead of "No route pinned".
    await _platform.pushSnapshot(
      route: route,
      now: DateTime.now(),
      t: t,
      l10n: l10n,
    );
    if (!ref.mounted) return BusWidgetPinOutcome.busy;

    final requested = await _platform.requestPin();
    if (!ref.mounted) return BusWidgetPinOutcome.busy;

    if (!requested) {
      await ref.read(pinnedRouteProvider.notifier).pin(route.id);
      return BusWidgetPinOutcome.manualAdd;
    }

    final token = ++_sessionToken;
    state = BusWidgetPinState(
      awaitingRouteId: route.id,
      lastEvent: state.lastEvent,
    );
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(
      pollInterval,
      (_) => unawaited(_checkPlaced(token: token, settleIfMissing: false)),
    );
    _giveUpTimer?.cancel();
    _giveUpTimer = Timer(
      giveUpAfter,
      () => unawaited(_checkPlaced(token: token, settleIfMissing: true)),
    );
    return BusWidgetPinOutcome.awaitingConfirmation;
  }

  void _onResume() {
    if (!state.isAwaiting) return;
    unawaited(_checkPlaced(token: _sessionToken, settleIfMissing: true));
  }

  Future<void> _checkPlaced({
    required int token,
    required bool settleIfMissing,
  }) async {
    if (!ref.mounted || token != _sessionToken || _checking) return;
    final routeId = state.awaitingRouteId;
    if (routeId == null) return;
    _checking = true;
    try {
      var placed = await _platform.hasPlacedWidget();
      if (!ref.mounted || token != _sessionToken) return;

      if (!placed && settleIfMissing) {
        // Launchers can report a freshly added widget a moment late.
        await Future<void>.delayed(lateReportDelay);
        if (!ref.mounted || token != _sessionToken) return;
        placed = await _platform.hasPlacedWidget();
        if (!ref.mounted || token != _sessionToken) return;
      }

      if (!placed && !settleIfMissing) return;

      _stopTimers();
      ++_sessionToken;

      if (placed) {
        await ref.read(pinnedRouteProvider.notifier).pin(routeId);
        if (!ref.mounted) return;
        await _platform.markPlaced();
      } else if (ref.read(pinnedRouteProvider).routeId == null) {
        // User cancelled or timed out with nothing pinned: roll back staged snapshot.
        await _platform.clear(t: ref.read(translationProvider));
      }

      if (!ref.mounted) return;
      state = BusWidgetPinState(
        awaitingRouteId: null,
        lastEvent: BusWidgetPinEvent(
          id: ++_eventSeq,
          routeId: routeId,
          placed: placed,
        ),
      );
    } finally {
      _checking = false;
    }
  }

  void _stopTimers() {
    _pollTimer?.cancel();
    _pollTimer = null;
    _giveUpTimer?.cancel();
    _giveUpTimer = null;
  }
}

final busWidgetPinProvider =
    NotifierProvider<BusWidgetPinNotifier, BusWidgetPinState>(
      BusWidgetPinNotifier.new,
    );
