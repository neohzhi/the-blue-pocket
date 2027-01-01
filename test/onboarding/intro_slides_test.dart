import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:the_blue_pocket/features/onboarding/intro_slides.dart';
import 'package:the_blue_pocket/features/onboarding/language_step.dart';
import 'package:the_blue_pocket/features/onboarding/sample_preview.dart';
import 'package:the_blue_pocket/l10n/app_language.dart';

import '../support/harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Widget slides({bool replay = false, List<String>? log}) => IntroSlides(
    replay: replay,
    onFinished: () => log?.add('finished'),
    onSkip: () => log?.add('skip'),
    onBackFromFirst: () => log?.add('back'),
  );

  Finder step(int n) => find.bySemanticsLabel('Step $n of 3');

  group('controls', () {
    testWidgets('Next walks through the slides; the last says Get started', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final log = <String>[];
      await pumpApp(tester, slides(log: log), size: const Size(360, 640));

      expect(IntroSlides.slideCount, 3);
      expect(step(1), findsOneWidget);
      expect(find.text('Next'), findsOneWidget);

      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      expect(step(2), findsOneWidget);

      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      expect(step(3), findsOneWidget);
      expect(find.text('Skip'), findsNothing);
      expect(find.text('Get started'), findsOneWidget);

      await tester.tap(find.text('Get started'));
      expect(log, ['finished']);
      handle.dispose();
    });

    testWidgets('Skip calls onSkip from any slide', (tester) async {
      final log = <String>[];
      await pumpApp(tester, slides(log: log), size: const Size(360, 640));
      await tester.tap(find.text('Skip'));
      expect(log, ['skip']);
    });

    testWidgets('the last button reads Done when replayed', (tester) async {
      final log = <String>[];
      await pumpApp(
        tester,
        slides(replay: true, log: log),
        size: const Size(360, 640),
      );
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();

      expect(find.text('Done'), findsOneWidget);
      // Replay shows where consent stands, and not as a question.
      expect(
        find.textContaining('You have not accepted the current Terms'),
        findsOneWidget,
      );
      await tester.tap(find.text('Done'));
      expect(log, ['finished']);
    });

    testWidgets('system Back steps back a slide, then calls onBackFromFirst', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final log = <String>[];
      await pumpApp(tester, slides(log: log), size: const Size(360, 640));

      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      expect(step(2), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(step(1), findsOneWidget);
      expect(
        log,
        isEmpty,
        reason: 'first Back only moves to the previous slide',
      );

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(log, ['back']);
      handle.dispose();
    });

    testWidgets('Skip and Next are at least 48dp tall', (tester) async {
      await pumpApp(tester, slides(), size: const Size(360, 640));
      expect(
        tester.getSize(find.byType(TextButton)).height,
        greaterThanOrEqualTo(48),
      );
      expect(
        tester.getSize(find.byType(FilledButton)).height,
        greaterThanOrEqualTo(48),
      );
    });

    testWidgets('LanguageStep Continue button omits forward arrow icon', (
      tester,
    ) async {
      await pumpApp(tester, LanguageStep(onContinue: () {}));
      expect(find.text('Continue'), findsOneWidget);
      expect(find.byIcon(Icons.arrow_forward_rounded), findsNothing);
    });

    testWidgets('IntroSlides Next button omits forward arrow icon', (
      tester,
    ) async {
      await pumpApp(tester, slides(), size: const Size(360, 640));
      expect(find.text('Next'), findsOneWidget);
      expect(find.byIcon(Icons.arrow_forward_rounded), findsNothing);
    });
  });

  group('layout at 360dp wide', () {
    for (final language in AppLanguage.values) {
      for (final scale in [1.0, 2.0]) {
        testWidgets('${language.name} at ${scale}x', (tester) async {
          await pumpApp(
            tester,
            slides(replay: true),
            language: language,
            textScale: scale,
            size: const Size(360, 640),
          );
          for (var i = 0; i < IntroSlides.slideCount; i++) {
            expect(tester.takeException(), isNull, reason: 'slide ${i + 1}');
            if (i < IntroSlides.slideCount - 1) {
              await tester.tap(find.byType(FilledButton));
              await tester.pumpAndSettle();
            }
          }
          expect(tester.takeException(), isNull);
        });
      }
    }
  });

  group('sample previews', () {
    testWidgets('show the SAMPLE tag and stay hidden from assistive tech', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpApp(tester, slides(), size: const Size(360, 640));

      expect(find.text('SAMPLE'), findsWidgets);
      // One short label stands in for the contents.
      expect(
        find.bySemanticsLabel('Sample of the campus map and Student Hub links'),
        findsOneWidget,
      );
      // The contents themselves are not in the semantics tree.
      expect(find.bySemanticsLabel('Campus Map'), findsNothing);
      handle.dispose();
    });

    testWidgets('take no taps and no focus', (tester) async {
      await pumpApp(tester, slides(), size: const Size(360, 640));
      final preview = find.byType(SamplePreview).first;
      expect(
        find.descendant(of: preview, matching: find.byType(IgnorePointer)),
        findsWidgets,
      );
      expect(
        find.descendant(of: preview, matching: find.byType(ExcludeFocus)),
        findsOneWidget,
      );
    });

    testWidgets('are no wider than 340dp, even on a wide screen', (
      tester,
    ) async {
      await pumpApp(tester, slides(), size: const Size(800, 640));
      expect(
        tester.getSize(find.byType(CampusSample)).width,
        lessThanOrEqualTo(SamplePreview.maxWidth),
      );
    });

    testWidgets('cap text scaling inside the preview only', (tester) async {
      await pumpApp(
        tester,
        slides(),
        textScale: 2.0,
        size: const Size(360, 640),
      );
      final inside = MediaQuery.textScalerOf(
        tester.element(find.byType(CampusSample)),
      );
      final outside = MediaQuery.textScalerOf(
        tester.element(find.byType(SamplePreview).first),
      );
      expect(
        inside.scale(10),
        lessThanOrEqualTo(10 * SamplePreview.maxTextScale),
      );
      expect(outside.scale(10), 20);
    });

    testWidgets('the SAMPLE tag follows the reading direction', (tester) async {
      await pumpApp(tester, slides(), size: const Size(360, 640));
      expect(
        find.descendant(
          of: find.byType(SamplePreview).first,
          matching: find.byType(PositionedDirectional),
        ),
        findsOneWidget,
      );
    });
  });
}
