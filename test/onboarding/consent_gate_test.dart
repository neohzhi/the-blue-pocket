import 'package:flutter/gestures.dart' show TapGestureRecognizer;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:the_blue_pocket/features/consent/launch_stage.dart';
import 'package:the_blue_pocket/features/consent/providers/consent_provider.dart';
import 'package:the_blue_pocket/features/onboarding/onboarding_flow.dart';

import '../support/harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<void> pumpFlow(
    WidgetTester tester,
    LaunchStage startAt, {
    double scale = 1.0,
  }) => pumpApp(
    tester,
    OnboardingFlow(startAt: startAt),
    textScale: scale,
    size: const Size(360, 640),
  );

  ProviderContainer containerOf(WidgetTester tester) =>
      ProviderScope.containerOf(tester.element(find.byType(OnboardingFlow)));

  FilledButton agreeButton(WidgetTester tester) => tester.widget<FilledButton>(
    find.widgetWithText(FilledButton, 'Agree & continue'),
  );

  group('consent screen', () {
    testWidgets('the box starts unticked and the button is disabled', (
      tester,
    ) async {
      await pumpFlow(tester, LaunchStage.consent);

      expect(tester.widget<Checkbox>(find.byType(Checkbox)).value, isFalse);
      expect(agreeButton(tester).onPressed, isNull);
    });

    testWidgets('ticking the box enables the button; unticking disables it', (
      tester,
    ) async {
      await pumpFlow(tester, LaunchStage.consent);

      await tester.ensureVisible(find.byType(Checkbox));
      await tester.pumpAndSettle();

      await tester.tap(find.byType(Checkbox));
      await tester.pump();
      expect(agreeButton(tester).onPressed, isNotNull);

      await tester.tap(find.byType(Checkbox));
      await tester.pump();
      expect(agreeButton(tester).onPressed, isNull);
    });

    testWidgets('tapping the label toggles the box', (tester) async {
      await pumpFlow(tester, LaunchStage.consent);

      final label = find.textContaining('I have read and agree to the');
      await tester.ensureVisible(label);
      await tester.pumpAndSettle();

      // Tap the non-link prefix ("I have read...") rather than the center,
      // which lands on the inline "Terms of Service" link.
      await tester.tapAt(tester.getTopLeft(label) + const Offset(8, 8));
      await tester.pump();
      expect(tester.widget<Checkbox>(find.byType(Checkbox)).value, isTrue);
    });

    testWidgets('tapping a link opens the document and does not toggle', (
      tester,
    ) async {
      await pumpFlow(tester, LaunchStage.consent);

      // The inline links are the document names inside the checkbox label.
      final label = find.byWidgetPredicate(
        (w) =>
            w is RichText &&
            w.text.toPlainText().startsWith('I have read and agree'),
      );
      final links = <TextSpan>[];
      tester.widget<RichText>(label).text.visitChildren((span) {
        if (span is TextSpan && span.recognizer != null) links.add(span);
        return true;
      });
      expect(links.map((s) => s.text), ['Terms of Service', 'Privacy Policy']);

      (links.first.recognizer! as TapGestureRecognizer).onTap!();
      await tester.pumpAndSettle();

      expect(find.text('Terms of Service for The Blue Pocket'), findsOneWidget);
      // Back on the consent screen, the box is still unticked.
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(tester.widget<Checkbox>(find.byType(Checkbox)).value, isFalse);
    });

    testWidgets('the row is at least 48dp tall', (tester) async {
      await pumpFlow(tester, LaunchStage.consent);
      final row = find.ancestor(
        of: find.byType(Checkbox),
        matching: find.byType(InkWell),
      );
      expect(tester.getSize(row.first).height, greaterThanOrEqualTo(48));
    });

    testWidgets('agreeing records the current version and timestamp', (
      tester,
    ) async {
      await pumpFlow(tester, LaunchStage.consent);
      await tester.ensureVisible(find.byType(Checkbox));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(Checkbox));
      await tester.pump();

      await tester.ensureVisible(find.text('Agree & continue'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Agree & continue'));
      await tester.pump();
      await tester.pump();

      expect(containerOf(tester).read(consentProvider), kTermsVersion);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getInt(ConsentNotifier.acceptedVersionKey), kTermsVersion);
      expect(prefs.getString(ConsentNotifier.acceptedAtKey), isNotNull);
    });

    testWidgets('lays out at 2x text on a 360dp phone', (tester) async {
      await pumpFlow(tester, LaunchStage.consent, scale: 2.0);
      expect(tester.takeException(), isNull);
    });

    testWidgets('shows visible heading on consent', (tester) async {
      await pumpFlow(tester, LaunchStage.consent);
      expect(find.text('Before you get started'), findsOneWidget);
    });

    testWidgets('re-consent leads with the "we updated" notice, no Back', (
      tester,
    ) async {
      await pumpFlow(tester, LaunchStage.reconsent);

      expect(find.text('Updated legal terms'), findsOneWidget);
      expect(
        find.textContaining('We updated the Terms of Service'),
        findsOneWidget,
      );
      expect(find.byIcon(Icons.adaptive.arrow_back), findsNothing);
    });
  });

  group('first-run order', () {
    testWidgets('starts on language, then the intro, then consent', (
      tester,
    ) async {
      await pumpFlow(tester, LaunchStage.language);
      expect(find.text('Agree & continue'), findsNothing);
      expect(find.text('Skip'), findsNothing);

      await tester.tap(find.byType(FilledButton));
      await tester.pumpAndSettle();
      expect(find.text('Skip'), findsOneWidget, reason: 'intro slides');

      await tester.tap(find.text('Skip'));
      await tester.pumpAndSettle();
      expect(find.text('Agree & continue'), findsOneWidget);
    });

    testWidgets('top-bar Back steps through intro slides before language', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpFlow(tester, LaunchStage.intro);
      expect(find.bySemanticsLabel('Step 1 of 3'), findsOneWidget);

      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('Step 2 of 3'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.adaptive.arrow_back));
      await tester.pumpAndSettle();
      expect(
        find.bySemanticsLabel('Step 1 of 3'),
        findsOneWidget,
        reason: 'top-bar Back steps to previous slide first',
      );
      expect(find.text('Skip'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.adaptive.arrow_back));
      await tester.pumpAndSettle();
      expect(find.text('Skip'), findsNothing);
      expect(find.text('Continue'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('Back from consent returns to the intro, not the app', (
      tester,
    ) async {
      await pumpFlow(tester, LaunchStage.consent);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(
        find.text('Get started'),
        findsOneWidget,
        reason: 'intro opens on its last slide',
      );
      expect(find.text('Agree & continue'), findsNothing);
    });
  });
}
