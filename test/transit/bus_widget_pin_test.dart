import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:the_blue_pocket/features/transit/data/route_registry.dart';
import 'package:the_blue_pocket/features/transit/providers/bus_widget_pin_provider.dart';
import 'package:the_blue_pocket/features/transit/providers/pinned_route_provider.dart';
import 'package:the_blue_pocket/l10n/app_language.dart';
import 'package:the_blue_pocket/l10n/app_translations.dart';
import 'package:the_blue_pocket/l10n/l10n.dart';
import 'package:the_blue_pocket/l10n/locale_provider.dart';

class _FakePinPlatform extends BusWidgetPinPlatform {
  bool placed = false;
  bool pinSupported = true;
  int pushCount = 0;
  int clearCount = 0;
  int markPlacedCount = 0;

  @override
  Future<bool> hasPlacedWidget() async => placed;

  @override
  Future<bool> requestPin() async => pinSupported;

  @override
  Future<void> pushSnapshot({
    required RouteDefinition route,
    required DateTime now,
    required Translate t,
    required AppLocalizations l10n,
  }) async {
    pushCount++;
  }

  @override
  Future<void> clear({required Translate t}) async {
    clearCount++;
  }

  @override
  Future<void> markPlaced() async {
    markPlacedCount++;
  }
}

void main() {
  late _FakePinPlatform platform;
  late Duration savedPoll;
  late Duration savedLate;
  late Duration savedGiveUp;

  setUpAll(ensureTranslationsLoaded);

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    platform = _FakePinPlatform();
    savedPoll = BusWidgetPinNotifier.pollInterval;
    savedLate = BusWidgetPinNotifier.lateReportDelay;
    savedGiveUp = BusWidgetPinNotifier.giveUpAfter;
    BusWidgetPinNotifier.pollInterval = const Duration(milliseconds: 20);
    BusWidgetPinNotifier.lateReportDelay = const Duration(milliseconds: 20);
    BusWidgetPinNotifier.giveUpAfter = const Duration(milliseconds: 120);
  });

  tearDown(() {
    BusWidgetPinNotifier.pollInterval = savedPoll;
    BusWidgetPinNotifier.lateReportDelay = savedLate;
    BusWidgetPinNotifier.giveUpAfter = savedGiveUp;
  });

  ProviderContainer makeContainer() {
    final container = ProviderContainer(
      overrides: [busWidgetPinPlatformProvider.overrideWithValue(platform)],
    );
    addTearDown(container.dispose);
    return container;
  }

  String tr(String key, [Map<String, String>? params]) =>
      translateKey(AppLanguage.en, key, params);

  Future<void> waitUntilSettled(ProviderContainer container) async {
    if (!container.read(busWidgetPinProvider).isAwaiting) return;
    final done = Completer<void>();
    final sub = container.listen(busWidgetPinProvider, (_, next) {
      if (!next.isAwaiting && !done.isCompleted) done.complete();
    });
    try {
      await done.future.timeout(const Duration(seconds: 5));
    } finally {
      sub.close();
    }
  }

  test(
    'stages snapshot before requestPin and confirms via polling without resume',
    () async {
      BusWidgetPinNotifier.giveUpAfter = const Duration(seconds: 5);
      final container = makeContainer();
      final route = allRoutes.first;

      final outcome = await container
          .read(busWidgetPinProvider.notifier)
          .startPin(route, tr, AppLanguage.en.l10n);
      expect(outcome, BusWidgetPinOutcome.awaitingConfirmation);
      expect(platform.pushCount, 1);
      expect(container.read(busWidgetPinProvider).awaitingRouteId, route.id);

      platform.placed = true;
      await waitUntilSettled(container);

      expect(container.read(busWidgetPinProvider).isAwaiting, isFalse);
      expect(container.read(pinnedRouteProvider).routeId, route.id);
      expect(platform.markPlacedCount, 1);
      expect(platform.clearCount, 0);
      expect(container.read(busWidgetPinProvider).lastEvent?.placed, isTrue);
    },
  );

  test(
    'rolls back staged snapshot when pin prompt times out cancelled',
    () async {
      final container = makeContainer();
      final route = allRoutes.first;

      await container
          .read(busWidgetPinProvider.notifier)
          .startPin(route, tr, AppLanguage.en.l10n);
      expect(platform.pushCount, 1);

      await waitUntilSettled(container);

      expect(container.read(busWidgetPinProvider).isAwaiting, isFalse);
      expect(container.read(pinnedRouteProvider).routeId, isNull);
      expect(platform.clearCount, 1);
      expect(container.read(busWidgetPinProvider).lastEvent?.placed, isFalse);
    },
  );
}
