import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:the_blue_pocket/features/hub/hub_links.dart';
import 'package:the_blue_pocket/features/hub/providers/hub_layout_provider.dart';
import 'package:the_blue_pocket/features/hub/providers/portal_shortcuts_provider.dart';
import 'package:the_blue_pocket/features/hub/shortcuts/portal_shortcut_service.dart';
import 'package:the_blue_pocket/l10n/app_language.dart';
import 'package:the_blue_pocket/l10n/app_translations.dart';
import 'package:the_blue_pocket/l10n/locale_provider.dart';

/// In-memory stand-in for the Android side.
class FakePortalShortcutPlatform implements PortalShortcutPlatform {
  bool supported = true;
  bool syncSupported = true;
  bool acceptPinRequests = true;
  bool syncSucceeds = true;
  final Set<String> pinned = {};
  final List<String> pinRequests = [];
  int syncCalls = 0;
  List<String> lastDynamicIds = const [];

  @override
  Future<bool> isPinSupported() async => supported;

  @override
  Future<bool> isSyncSupported() async => syncSupported;

  @override
  Future<bool> requestPin(PortalShortcutSpec spec) async {
    pinRequests.add(spec.id);
    return acceptPinRequests;
  }

  @override
  Future<Set<String>> pinnedIds() async => {...pinned};

  @override
  Future<bool> sync({
    required List<PortalShortcutSpec> specs,
    required List<String> dynamicIds,
    required String disabledMessage,
  }) async {
    syncCalls++;
    lastDynamicIds = dynamicIds;
    return syncSucceeds;
  }
}

Future<PortalShortcutSpec> _fakeSpec(PortalLink link, Translate t) async =>
    PortalShortcutSpec(
      id: link.id,
      label: t(link.titleKey),
      longLabel: t(link.titleKey),
      url: link.url,
      iconPng: Uint8List(0),
    );

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(ensureTranslationsLoaded);
  final link = kPinnablePortalLinks.first;

  late FakePortalShortcutPlatform platform;
  late ProviderContainer container;

  String t(String key, [Map<String, String>? params]) => key;

  PortalShortcutsNotifier notifier() =>
      container.read(portalShortcutsProvider.notifier);
  PortalShortcutsState state() => container.read(portalShortcutsProvider);

  Future<void> leaveAndReturn() async {
    binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  }

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    PortalShortcutsNotifier.pollInterval = const Duration(milliseconds: 20);
    PortalShortcutsNotifier.lateReportDelay = const Duration(milliseconds: 10);
    PortalShortcutsNotifier.layoutSyncDebounce = const Duration(
      milliseconds: 20,
    );

    platform = FakePortalShortcutPlatform();
    container = ProviderContainer(
      overrides: [
        portalShortcutPlatformProvider.overrideWithValue(platform),
        portalSpecBuilderProvider.overrideWithValue(_fakeSpec),
      ],
    );
  });

  tearDown(() {
    container.dispose();
    PortalShortcutsNotifier.pollInterval = const Duration(seconds: 1);
    PortalShortcutsNotifier.lateReportDelay = const Duration(seconds: 1);
    PortalShortcutsNotifier.layoutSyncDebounce = const Duration(
      milliseconds: 500,
    );
  });

  test('load() reads support and what is already pinned', () async {
    platform.pinned.add('osi');
    await notifier().load();

    expect(state().supported, isTrue);
    expect(state().pinned, {'osi'});
  });

  test('re-reads what is pinned when the app returns to the foreground', () async {
    platform.pinned.add('osi');
    await notifier().load();
    expect(state().pinned, {'osi'});

    // The user removes the shortcut from the Home Screen while the app is away.
    platform.pinned.clear();
    await leaveAndReturn();
    await Future<void>.delayed(const Duration(milliseconds: 20));

    expect(state().pinned, isEmpty);
  });

  test('unsupported platforms never reach the native side', () async {
    platform.supported = false;
    await notifier().load();

    expect(await notifier().requestPin(link, t), PortalPinOutcome.unsupported);
    expect(platform.pinRequests, isEmpty);
  });

  test(
    'a launcher that refuses the request reports failed and clears the spinner',
    () async {
      await notifier().load();
      platform.acceptPinRequests = false;

      expect(await notifier().requestPin(link, t), PortalPinOutcome.failed);
      expect(state().awaiting, isEmpty);
    },
  );

  test('accepting the prompt settles as added', () async {
    await notifier().load();

    final outcome = notifier().requestPin(link, t);
    await Future<void>.delayed(Duration.zero);
    expect(state().awaiting, {link.id});

    platform.pinned.add(link.id);
    await leaveAndReturn();

    expect(await outcome, PortalPinOutcome.added);
    expect(state().awaiting, isEmpty);
    expect(state().pinned, contains(link.id));
  });

  test(
    'declining the prompt settles as dismissed once the app is back',
    () async {
      await notifier().load();

      final outcome = notifier().requestPin(link, t);
      await Future<void>.delayed(Duration.zero);
      await leaveAndReturn();

      expect(await outcome, PortalPinOutcome.dismissed);
      expect(state().awaiting, isEmpty);
      expect(state().pinned, isNot(contains(link.id)));
    },
  );

  test(
    'a launcher that never leaves the foreground is caught by polling',
    () async {
      await notifier().load();

      final outcome = notifier().requestPin(link, t);
      await Future<void>.delayed(Duration.zero);
      platform.pinned.add(link.id); // no lifecycle change at all

      expect(await outcome, PortalPinOutcome.added);
    },
  );

  test('a second tap while the prompt is open is ignored', () async {
    await notifier().load();

    final first = notifier().requestPin(link, t);
    await Future<void>.delayed(Duration.zero);

    expect(await notifier().requestPin(link, t), PortalPinOutcome.busy);
    expect(platform.pinRequests, [link.id]);

    platform.pinned.add(link.id);
    expect(await first, PortalPinOutcome.added);
  });

  group('syncDefinitions', () {
    test('publishes the first links as long-press shortcuts', () async {
      await notifier().syncDefinitions();

      expect(platform.syncCalls, 1);
      expect(platform.lastDynamicIds, [
        for (final l in kPinnablePortalLinks.take(kDynamicShortcutCount)) l.id,
      ]);
    });

    test('does nothing the second time when nothing changed', () async {
      await notifier().syncDefinitions();
      await notifier().syncDefinitions();

      expect(platform.syncCalls, 1);
    });

    test('retries after a failed sync instead of remembering it', () async {
      platform.syncSucceeds = false;
      await notifier().syncDefinitions();
      await notifier().syncDefinitions();

      expect(platform.syncCalls, 2);
    });

    test('long-press shortcuts follow the Hub order and choices', () async {
      await notifier().syncDefinitions();
      expect(platform.lastDynamicIds.first, kPinnablePortalLinks.first.id);

      // Moving a link, or hiding one, re-syncs by itself.
      await container.read(hubLayoutProvider.notifier).move('library', 0);
      await Future<void>.delayed(const Duration(milliseconds: 200));
      expect(platform.lastDynamicIds.first, 'library');

      await container
          .read(hubLayoutProvider.notifier)
          .setVisible('library', false);
      await Future<void>.delayed(const Duration(milliseconds: 200));
      expect(platform.lastDynamicIds, isNot(contains('library')));
    });

    test('re-syncs when the language changes', () async {
      await notifier().syncDefinitions();
      await container.read(localeProvider.notifier).setLanguage(AppLanguage.ms);
      await notifier().syncDefinitions();

      expect(platform.syncCalls, 2);
    });

    test('skips spec building entirely when sync is unsupported', () async {
      var buildCalls = 0;
      final unsupportedPlatform = FakePortalShortcutPlatform()
        ..syncSupported = false;
      final c = ProviderContainer(
        overrides: [
          portalShortcutPlatformProvider.overrideWithValue(unsupportedPlatform),
          portalSpecBuilderProvider.overrideWithValue((link, t) async {
            buildCalls++;
            return _fakeSpec(link, t);
          }),
        ],
      );
      addTearDown(c.dispose);

      await c.read(portalShortcutsProvider.notifier).syncDefinitions();

      expect(buildCalls, 0);
      expect(unsupportedPlatform.syncCalls, 0);
    });

    test(
      'rejects a second pin request while another portal is awaiting',
      () async {
        await notifier().load();
        final first = notifier().requestPin(
          kPinnablePortalLinks[0],
          container.read(localeProvider.notifier).t,
        );
        final second = await notifier().requestPin(
          kPinnablePortalLinks[1],
          container.read(localeProvider.notifier).t,
        );
        expect(second, PortalPinOutcome.busy);

        platform.pinned.add(kPinnablePortalLinks[0].id);
        binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        await expectLater(first, completion(PortalPinOutcome.added));
      },
    );
  });
}
