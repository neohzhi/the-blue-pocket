import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:the_blue_pocket/features/hub/hub_links.dart';
import 'package:the_blue_pocket/features/hub/hub_screen.dart';
import 'package:the_blue_pocket/features/hub/providers/portal_shortcuts_provider.dart';
import 'package:the_blue_pocket/features/hub/shortcuts/portal_shortcut_service.dart';
import 'package:the_blue_pocket/l10n/app_language.dart';
import 'package:the_blue_pocket/l10n/locale_provider.dart';

import '../support/harness.dart';
import 'portal_shortcuts_provider_test.dart' show FakePortalShortcutPlatform;

Future<PortalShortcutSpec> _fakeSpec(PortalLink link, Translate t) async =>
    PortalShortcutSpec(
      id: link.id,
      label: t(link.titleKey),
      longLabel: t(link.titleKey),
      url: link.url,
      iconPng: Uint8List(0),
    );

/// Pumps the Hub and, when [supported], lets the notifier discover support the way
/// bootstrap does before the first frame.
Future<FakePortalShortcutPlatform> _pumpHub(
  WidgetTester tester, {
  required bool supported,
  AppLanguage language = AppLanguage.en,
  double textScale = 1.0,
}) async {
  final platform = FakePortalShortcutPlatform()..supported = supported;

  await pumpApp(
    tester,
    const HubScreen(),
    language: language,
    textScale: textScale,
    overrides: [
      portalShortcutPlatformProvider.overrideWithValue(platform),
      portalSpecBuilderProvider.overrideWithValue(_fakeSpec),
    ],
  );

  final container = ProviderScope.containerOf(
    tester.element(find.byType(HubScreen)),
  );
  await container.read(portalShortcutsProvider.notifier).load();
  await tester.pump();
  return platform;
}

void main() {
  setUp(() {
    PortalShortcutsNotifier.pollInterval = const Duration(milliseconds: 50);
  });

  tearDown(() {
    PortalShortcutsNotifier.pollInterval = const Duration(seconds: 1);
  });

  testWidgets('no shortcut buttons where pinning is unsupported', (
    tester,
  ) async {
    await _pumpHub(tester, supported: false);

    expect(find.byIcon(Icons.add_to_home_screen), findsNothing);
    expect(find.byIcon(Icons.open_in_new), findsWidgets);
  });

  testWidgets('tapping the button pins that portal without opening it', (
    tester,
  ) async {
    final platform = await _pumpHub(tester, supported: true);

    expect(find.byIcon(Icons.add_to_home_screen), findsWidgets);
    expect(find.byIcon(Icons.open_in_new), findsNothing);

    await tester.tap(find.byIcon(Icons.add_to_home_screen).first);
    await tester.pump();
    expect(platform.pinRequests, [kPinnablePortalLinks.first.id]);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    // The user accepts in the launcher's prompt.
    platform.pinned.add(kPinnablePortalLinks.first.id);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump();

    expect(find.text('URLearn added to your Home Screen'), findsOneWidget);
    expect(find.byIcon(Icons.check_circle_rounded), findsOneWidget);

    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  });

  group('shortcut buttons lay out without overflow on a small phone', () {
    for (final language in AppLanguage.values) {
      for (final scale in kTextScales) {
        testWidgets('${language.name} at ${scale}x', (tester) async {
          await _pumpHub(
            tester,
            supported: true,
            language: language,
            textScale: scale,
          );
          await scrollThrough(tester);

          expect(tester.takeException(), isNull);
        });
      }
    }
  });
}
