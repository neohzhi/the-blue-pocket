import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:the_blue_pocket/features/hub/customize/customize_hub_links_screen.dart';
import 'package:the_blue_pocket/features/hub/hub_links.dart';
import 'package:the_blue_pocket/features/hub/hub_screen.dart';
import 'package:the_blue_pocket/features/hub/providers/hub_layout_provider.dart';
import 'package:the_blue_pocket/l10n/app_language.dart';
import 'package:the_blue_pocket/l10n/app_translations.dart';

import '../support/harness.dart';

ProviderContainer _container(WidgetTester tester, Type screen) =>
    ProviderScope.containerOf(tester.element(find.byType(screen)));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(ensureTranslationsLoaded);

  testWidgets('lists every portal with a switch and move buttons', (
    tester,
  ) async {
    await pumpApp(tester, const CustomizeHubLinksScreen());

    expect(find.text('URLearn'), findsOneWidget);
    expect(find.byType(Switch), findsWidgets);
    expect(find.byTooltip('Move URLearn down'), findsOneWidget);
    // The first can't move up, the last can't move down.
    expect(
      tester
          .widget<IconButton>(
            find.widgetWithIcon(IconButton, Icons.arrow_upward_rounded).first,
          )
          .onPressed,
      isNull,
    );
  });

  testWidgets('tapping a row hides and shows that portal', (tester) async {
    await pumpApp(tester, const CustomizeHubLinksScreen());
    final container = _container(tester, CustomizeHubLinksScreen);

    await tester.tap(find.text('URLearn'));
    await tester.pump();
    expect(container.read(hubLayoutProvider).hidden, {'urlearn'});

    await tester.tap(find.text('URLearn'));
    await tester.pump();
    expect(container.read(hubLayoutProvider).hidden, isEmpty);
  });

  testWidgets('the move buttons reorder the list', (tester) async {
    await pumpApp(tester, const CustomizeHubLinksScreen());
    final container = _container(tester, CustomizeHubLinksScreen);

    await tester.tap(find.byTooltip('Move URLearn down'));
    await tester.pump();

    final order = container
        .read(orderedAcademicLinksProvider)
        .map((l) => l.id)
        .toList();
    expect(order.take(2), ['osi', 'urlearn']);
  });

  testWidgets('the last visible portal cannot be switched off', (tester) async {
    await pumpApp(tester, const CustomizeHubLinksScreen());
    final container = _container(tester, CustomizeHubLinksScreen);
    final notifier = container.read(hubLayoutProvider.notifier);

    for (final link in kAcademicLinks.skip(1)) {
      await notifier.setVisible(link.id, false);
    }
    await tester.pump();
    await notifier.setVisible(kAcademicLinks.first.id, false);
    await tester.pump();

    expect(container.read(visibleAcademicLinksProvider).length, 1);
    // Links that start hidden never enter `hidden`; the others (all but the one
    // still showing) do.
    final shownByDefault = kAcademicLinks.where((l) => !l.defaultHidden).length;
    expect(container.read(hubLayoutProvider).hidden.length, shownByDefault - 1);
  });

  testWidgets('Reset to default is disabled until something changed', (
    tester,
  ) async {
    await pumpApp(tester, const CustomizeHubLinksScreen());
    final container = _container(tester, CustomizeHubLinksScreen);
    final reset = find.widgetWithText(TextButton, 'Reset to default');

    await tester.scrollUntilVisible(
      reset,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(tester.widget<TextButton>(reset).onPressed, isNull);

    await container.read(hubLayoutProvider.notifier).move('library', 0);
    await tester.pump();
    expect(tester.widget<TextButton>(reset).onPressed, isNotNull);

    await tester.tap(reset);
    await tester.pump();
    expect(container.read(hubLayoutProvider).isDefault, isTrue);
    await tester.pumpAndSettle(const Duration(seconds: 5));
  });

  testWidgets('the Hub follows the chosen order and choices', (tester) async {
    await pumpApp(tester, const HubScreen());
    final container = _container(tester, HubScreen);
    final notifier = container.read(hubLayoutProvider.notifier);

    // Default: URLearn is the first card, so it sits left of OSI.
    expect(
      tester.getTopLeft(find.text('URLearn')).dx,
      lessThan(tester.getTopLeft(find.text('OSI Portal')).dx),
    );

    await notifier.move('osi', 0);
    await tester.pump();
    expect(
      tester.getTopLeft(find.text('OSI Portal')).dx,
      lessThan(tester.getTopLeft(find.text('URLearn')).dx),
    );

    await notifier.setVisible('urlearn', false);
    await tester.pump();
    expect(find.text('URLearn'), findsNothing);
  });

  group('every row uses the same layout', () {
    // Vertical gap between a row's move button and its switch: ~0 when the buttons
    // sit beside the toggle, a full row apart when they are stacked under it.
    Set<bool> stackedFlags(WidgetTester tester) {
      final ups = find.widgetWithIcon(IconButton, Icons.arrow_upward_rounded);
      final switches = find.byType(Switch);
      final rows = ups.evaluate().length < switches.evaluate().length
          ? ups.evaluate().length
          : switches.evaluate().length;
      expect(rows, greaterThan(0));

      return {
        for (var i = 0; i < rows; i++)
          (tester.getCenter(ups.at(i)).dy - tester.getCenter(switches.at(i)).dy)
                  .abs() >
              24,
      };
    }

    for (final language in AppLanguage.values) {
      for (final scale in kTextScales) {
        testWidgets('${language.name} at ${scale}x', (tester) async {
          await pumpApp(
            tester,
            const CustomizeHubLinksScreen(),
            language: language,
            textScale: scale,
          );

          expect(
            stackedFlags(tester).length,
            1,
            reason: 'rows differ in layout',
          );
        });
      }
    }

    testWidgets('Malay on a wide phone keeps the buttons beside the toggle', (
      tester,
    ) async {
      // Test font (Ahem) uses 15.5 dp square glyphs, so 520 dp is needed for
      // Malay titles to fit in two lines beside the toggle.
      await pumpApp(
        tester,
        const CustomizeHubLinksScreen(),
        language: AppLanguage.ms,
        size: const Size(520, 900),
      );

      expect(stackedFlags(tester), {false});
      expect(tester.takeException(), isNull);
    });
  });

  group('accessibility', () {
    for (final scale in [1.0, 2.0]) {
      testWidgets('tap targets and labels at ${scale}x', (tester) async {
        final handle = tester.ensureSemantics();
        await pumpApp(
          tester,
          const CustomizeHubLinksScreen(),
          textScale: scale,
        );

        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        handle.dispose();
      });
    }

    testWidgets(
      'each row is one labelled stop and its buttons say what they move',
      (tester) async {
        final handle = tester.ensureSemantics();
        await pumpApp(tester, const CustomizeHubLinksScreen());

        // One merged, labelled node per row (not separate text / switch stops).
        expect(find.bySemanticsLabel('URLearn'), findsOneWidget);
        expect(find.byTooltip('Move URLearn down'), findsOneWidget);
        handle.dispose();
      },
    );
  });

  group('lays out without overflow on a small phone', () {
    for (final language in AppLanguage.values) {
      for (final scale in kTextScales) {
        testWidgets('${language.name} at ${scale}x', (tester) async {
          await pumpApp(
            tester,
            const CustomizeHubLinksScreen(),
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
