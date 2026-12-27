import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:the_blue_pocket/features/hub/hub_links.dart';
import 'package:the_blue_pocket/features/hub/providers/portal_shortcuts_provider.dart';
import 'package:the_blue_pocket/features/hub/shortcuts/portal_shortcut_service.dart';
import 'package:the_blue_pocket/features/settings/settings_screen.dart';
import 'package:the_blue_pocket/features/transit/providers/pinned_route_provider.dart';
import 'package:the_blue_pocket/features/widgets_shortcuts/widgets_shortcuts_screen.dart';
import 'package:the_blue_pocket/l10n/app_language.dart';
import 'package:the_blue_pocket/l10n/app_translations.dart';
import 'package:the_blue_pocket/l10n/locale_provider.dart';

import '../hub/portal_shortcuts_provider_test.dart'
    show FakePortalShortcutPlatform;
import '../support/harness.dart';

Future<PortalShortcutSpec> _fakeSpec(PortalLink link, Translate t) async =>
    PortalShortcutSpec(
      id: link.id,
      label: t(link.titleKey),
      longLabel: t(link.titleKey),
      url: link.url,
      iconPng: Uint8List(0),
    );

class _PinnedRouteStub extends PinnedRouteNotifier {
  @override
  PinnedRouteState build() =>
      const PinnedRouteState(routeId: 'pauh_putra_uniciti');
}

Future<FakePortalShortcutPlatform> _pump(
  WidgetTester tester,
  Widget home, {
  bool supported = true,
  AppLanguage language = AppLanguage.en,
  double textScale = 1.0,
}) async {
  final platform = FakePortalShortcutPlatform()..supported = supported;

  await pumpApp(
    tester,
    home,
    language: language,
    textScale: textScale,
    overrides: [
      portalShortcutPlatformProvider.overrideWithValue(platform),
      portalSpecBuilderProvider.overrideWithValue(_fakeSpec),
    ],
  );

  final container = ProviderScope.containerOf(
    tester.element(find.byType(home.runtimeType)),
  );
  await container.read(portalShortcutsProvider.notifier).load();
  await tester.pump();
  return platform;
}

/// Runs [body] as [platform]. The override must be cleared inside the test body
/// (not in tearDown), or flutter_test reports it as leaked.
void platformTest(
  String name,
  TargetPlatform platform,
  Future<void> Function(WidgetTester tester) body,
) {
  testWidgets(name, (tester) async {
    debugDefaultTargetPlatformOverride = platform;
    try {
      await body(tester);
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(ensureTranslationsLoaded);

  setUp(() {
    PortalShortcutsNotifier.pollInterval = const Duration(milliseconds: 50);
  });

  tearDown(() {
    PortalShortcutsNotifier.pollInterval = const Duration(seconds: 1);
  });

  testWidgets('Settings has a Widgets & Shortcuts row that opens the screen', (
    tester,
  ) async {
    await _pump(tester, const SettingsScreen());

    final row = find.text('Widgets & Shortcuts');
    await tester.scrollUntilVisible(
      row,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(row);
    await tester.pumpAndSettle();
    await tester.tap(row);
    await tester.pumpAndSettle();

    expect(find.byType(WidgetsShortcutsScreen), findsOneWidget);
    expect(find.text('Bus Timetable Widget'), findsOneWidget);
  });

  platformTest(
    'Android: lists every portal and adds one on tap',
    TargetPlatform.android,
    (tester) async {
      final platform = await _pump(tester, const WidgetsShortcutsScreen());

      expect(find.text('Portal Shortcuts'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('URLearn'),
        200,
        scrollable: find.byType(Scrollable).first,
      );

      await tester.tap(find.text('URLearn'));
      await tester.pump();
      expect(platform.pinRequests, ['urlearn']);

      platform.pinned.add('urlearn');
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump();

      expect(find.text('Added'), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
    },
  );

  platformTest(
    'Android launcher without pin support explains the alternative',
    TargetPlatform.android,
    (tester) async {
      await _pump(tester, const WidgetsShortcutsScreen(), supported: false);

      await tester.scrollUntilVisible(
        find.textContaining('doesn\'t let apps add shortcuts'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Add'), findsNothing);
    },
  );

  platformTest(
    'iOS: shows the Quick Links widget and how to add it',
    TargetPlatform.iOS,
    (tester) async {
      await _pump(tester, const WidgetsShortcutsScreen(), supported: false);

      await tester.scrollUntilVisible(
        find.text('Quick Links Widget'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Portal Shortcuts'), findsNothing);
      expect(find.text('How to add a widget'), findsOneWidget);
    },
  );

  platformTest(
    'iOS: keeps How to add a widget visible when route is pinned but widget is not placed',
    TargetPlatform.iOS,
    (tester) async {
      await pumpApp(
        tester,
        const WidgetsShortcutsScreen(),
        overrides: [
          pinnedRouteProvider.overrideWith(_PinnedRouteStub.new),
          portalShortcutPlatformProvider.overrideWithValue(
            FakePortalShortcutPlatform()..supported = false,
          ),
          portalSpecBuilderProvider.overrideWithValue(_fakeSpec),
        ],
      );
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('How to add a widget'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('How to add a widget'), findsOneWidget);
    },
  );

  group('accessibility', () {
    for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
      for (final scale in [1.0, 2.0]) {
        platformTest(
          '${platform.name} at ${scale}x: tap targets and labels',
          platform,
          (tester) async {
            final handle = tester.ensureSemantics();
            await _pump(
              tester,
              const WidgetsShortcutsScreen(),
              textScale: scale,
              supported: platform == TargetPlatform.android,
            );

            await expectLater(
              tester,
              meetsGuideline(androidTapTargetGuideline),
            );
            await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
            await expectLater(
              tester,
              meetsGuideline(labeledTapTargetGuideline),
            );
            handle.dispose();
          },
        );
      }
    }

    platformTest(
      'Android: every portal row is one labelled button',
      TargetPlatform.android,
      (tester) async {
        final handle = tester.ensureSemantics();
        await _pump(tester, const WidgetsShortcutsScreen());
        await tester.scrollUntilVisible(
          find.text('URLearn'),
          200,
          scrollable: find.byType(Scrollable).first,
        );

        expect(
          find.bySemanticsLabel('Add URLearn to Home Screen'),
          findsOneWidget,
        );
        handle.dispose();
      },
    );
  });

  group('lays out without overflow on a small phone', () {
    for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
      for (final language in AppLanguage.values) {
        for (final scale in kTextScales) {
          platformTest(
            '${platform.name} ${language.name} at ${scale}x',
            platform,
            (tester) async {
              await _pump(
                tester,
                const WidgetsShortcutsScreen(),
                language: language,
                textScale: scale,
                supported: platform == TargetPlatform.android,
              );
              await scrollThrough(tester);

              expect(tester.takeException(), isNull);
            },
          );
        }
      }
    }
  });
}
