import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:the_blue_pocket/features/transit/data/route_registry.dart';
import 'package:the_blue_pocket/features/transit/transit_screen.dart';
import 'package:the_blue_pocket/features/transit/widgets/marquee_text.dart';
import 'package:the_blue_pocket/features/transit/widgets/schedule_section.dart';
import 'package:the_blue_pocket/l10n/app_language.dart';
import 'package:the_blue_pocket/l10n/l10n.dart';

import '../support/harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('lays out without overflow on a small phone', () {
    for (final language in AppLanguage.values) {
      for (final scale in kTextScales) {
        testWidgets('${language.name} at ${scale}x', (tester) async {
          await pumpApp(
            tester,
            const TransitScreen(),
            language: language,
            textScale: scale,
          );
          await scrollThrough(tester);

          expect(tester.takeException(), isNull);
        });

        // The Friday notice has the longest headline.
        testWidgets('${language.name} at ${scale}x on a Friday', (
          tester,
        ) async {
          await pumpApp(
            tester,
            const TransitScreen(),
            language: language,
            textScale: scale,
            at: kFridayNoon,
          );
          await scrollThrough(tester);

          expect(tester.takeException(), isNull);
        });
      }
    }
  });

  testWidgets('shows the screen title', (tester) async {
    await pumpApp(tester, const TransitScreen());

    expect(find.text(AppLanguage.en.l10n.transit_title), findsOneWidget);
  });

  group('notice bar', () {
    // The Friday headline is long enough to need scrolling on a 320 wide phone.
    testWidgets('scrolls by default', (tester) async {
      await pumpApp(tester, const TransitScreen(), at: kFridayNoon);

      expect(tester.hasRunningAnimations, isTrue);
    });

    testWidgets('does not scroll when reduced motion is on', (tester) async {
      await pumpApp(
        tester,
        const TransitScreen(),
        reduceMotion: true,
        at: kFridayNoon,
      );

      expect(tester.hasRunningAnimations, isFalse);
      expect(tester.takeException(), isNull);
    });

    testWidgets('cancels pending start timer when widened during delay', (
      tester,
    ) async {
      const style = TextStyle(fontSize: 14);
      const text = 'A moderately long bus notice message';
      Widget box(double width) => MaterialApp(
        home: Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: width,
              child: const MarqueeText(text: text, style: style),
            ),
          ),
        ),
      );

      await tester.pumpWidget(box(120));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpWidget(box(900));
      await tester.pump(const Duration(seconds: 2));

      expect(tester.hasRunningAnimations, isFalse);
    });
  });

  group('service ended banner', () {
    testWidgets('stays hidden while last bus is still running', (tester) async {
      final route = allRoutes.firstWhere((r) => r.id == 'pauh_putra_uniciti');
      // Last bus departs 23:00 MYT (15:00 UTC) and takes 80 min (until 00:20).
      final enRoute = DateTime.utc(2026, 12, 9, 15, 20);
      await pumpApp(
        tester,
        SingleChildScrollView(child: ScheduleSection(route: route)),
        at: enRoute,
      );

      expect(find.textContaining('service has ended'), findsNothing);
    });

    testWidgets('carries Friday 23:00 trip into Saturday 00:05 MYT', (
      tester,
    ) async {
      final route = allRoutes.firstWhere((r) => r.id == 'pauh_putra_uniciti');
      // 2026-12-11 16:05 UTC == 2026-12-12 (Sat) 00:05 MYT.
      final satCarryover = DateTime.utc(2026, 12, 11, 16, 5);
      await pumpApp(
        tester,
        SingleChildScrollView(child: ScheduleSection(route: route)),
        at: satCarryover,
      );

      expect(find.textContaining('No buses are running'), findsNothing);
      expect(find.textContaining('service has ended'), findsNothing);
    });

    testWidgets(
      'shows no services at Saturday 00:20 MYT after carryover finishes',
      (tester) async {
        final route = allRoutes.firstWhere((r) => r.id == 'pauh_putra_uniciti');
        // 2026-12-11 16:20 UTC == 2026-12-12 (Sat) 00:20 MYT.
        final satDone = DateTime.utc(2026, 12, 11, 16, 20);
        await pumpApp(
          tester,
          SingleChildScrollView(child: ScheduleSection(route: route)),
          at: satDone,
        );

        expect(find.textContaining('No buses are running'), findsOneWidget);
        expect(find.textContaining('service has ended'), findsNothing);
      },
    );

    testWidgets('shows Tuesday first bus after Monday carryover finishes', (
      tester,
    ) async {
      final route = allRoutes.firstWhere((r) => r.id == 'pauh_putra_uniciti');
      // 2026-12-07 16:20 UTC == 2026-12-08 (Tue) 00:20 MYT.
      final tueAfterCarryover = DateTime.utc(2026, 12, 7, 16, 20);
      await pumpApp(
        tester,
        SingleChildScrollView(child: ScheduleSection(route: route)),
        at: tueAfterCarryover,
      );

      expect(find.textContaining('service has ended'), findsNothing);
      expect(find.textContaining('Buses start running'), findsOneWidget);
      expect(find.text('Next bus'), findsOneWidget);
    });

    testWidgets('labels departed in-progress bus as Last departed', (
      tester,
    ) async {
      final route = allRoutes.firstWhere((r) => r.id == 'pauh_putra_uniciti');
      // 23:00 MYT departure (15:00 UTC), 80 min duration.
      final enRoute = DateTime.utc(2026, 12, 9, 15, 20);
      await pumpApp(
        tester,
        SingleChildScrollView(child: ScheduleSection(route: route)),
        at: enRoute,
      );

      expect(find.text('Last departed'), findsOneWidget);
      expect(find.text('Current Bus'), findsNothing);
    });
  });
}
