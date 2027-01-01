import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:the_blue_pocket/features/map/widgets/map_search_bar.dart';
import 'package:the_blue_pocket/features/map/widgets/quick_chip.dart';
import 'package:the_blue_pocket/shared/campus/campus_data.dart';

import '../../support/harness.dart';

void main() {
  testWidgets('category chip browses results without focusing TextField', (
    tester,
  ) async {
    await pumpApp(
      tester,
      Scaffold(
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: MapSearchBar(
            campuses: campuses,
            onCampusSelected: (_) {},
            allCampusPois: campusPois,
            onPoiSelected: (_, _) {},
          ),
        ),
      ),
      size: const Size(360, 640),
    );

    await tester.tap(find.byType(QuickChip).first);
    await tester.pumpAndSettle();

    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.focusNode?.hasFocus, isFalse);
    // Results list shows immediately without summoning keyboard.
    expect(find.byType(ListTile), findsWidgets);
    // Campus selector hides while searching and Back button appears.
    expect(find.byIcon(Icons.adaptive.arrow_back), findsOneWidget);

    await tester.tap(find.byIcon(Icons.adaptive.arrow_back));
    await tester.pumpAndSettle();
    expect(find.byType(ListTile), findsNothing);
    expect(find.byType(QuickChip), findsWidgets);
  });

  testWidgets(
    'results remain reachable via sheet when vertical space is tight',
    (tester) async {
      await pumpApp(
        tester,
        MediaQuery(
          data: const MediaQueryData(
            size: Size(360, 640),
            viewInsets: EdgeInsets.only(bottom: 480),
          ),
          child: Scaffold(
            resizeToAvoidBottomInset: false,
            body: Padding(
              padding: const EdgeInsets.all(16),
              child: MapSearchBar(
                campuses: campuses,
                onCampusSelected: (_) {},
                allCampusPois: campusPois,
                onPoiSelected: (_, _) {},
              ),
            ),
          ),
        ),
        size: const Size(360, 640),
      );

      await tester.tap(find.byType(QuickChip).first);
      await tester.pumpAndSettle();

      // Compact summary bar replaces vanished SizedBox.shrink().
      final summaryBar = find.textContaining(RegExp(r'\d+ results?|1 result'));
      expect(summaryBar, findsOneWidget);

      await tester.tap(summaryBar);
      await tester.pumpAndSettle();

      expect(find.byType(ListTile), findsWidgets);
    },
  );

  testWidgets(
    'results use sentence-case category chip without bullet chain or wide tracking',
    (tester) async {
      await pumpApp(
        tester,
        Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: MapSearchBar(
              campuses: campuses,
              onCampusSelected: (_) {},
              allCampusPois: campusPois,
              onPoiSelected: (_, _) {},
            ),
          ),
        ),
        size: const Size(360, 640),
      );

      await tester.tap(find.byType(QuickChip).first);
      await tester.pumpAndSettle();

      expect(find.byType(ListTile), findsWidgets);
      expect(find.textContaining(' • '), findsNothing);
      expect(find.text('ACADEMIC'), findsNothing);
      expect(find.text('Academic'), findsWidgets);
      for (final text in tester.widgetList<Text>(
        find.descendant(of: find.byType(ListTile), matching: find.byType(Text)),
      )) {
        expect(text.style?.letterSpacing, isNot(0.4));
      }
    },
  );

  testWidgets(
    'handles landscape with keyboard without overflow and opens results sheet',
    (tester) async {
      await pumpApp(
        tester,
        MediaQuery(
          data: const MediaQueryData(
            size: Size(640, 320),
            viewInsets: EdgeInsets.only(bottom: 160),
          ),
          child: Scaffold(
            resizeToAvoidBottomInset: false,
            body: Padding(
              padding: const EdgeInsets.all(16),
              child: MapSearchBar(
                campuses: campuses,
                onCampusSelected: (_) {},
                allCampusPois: campusPois,
                onPoiSelected: (_, _) {},
              ),
            ),
          ),
        ),
        size: const Size(640, 320),
      );

      await tester.tap(find.byType(QuickChip).first);
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      final summaryBar = find.textContaining(RegExp(r'\d+ results?|1 result'));
      expect(summaryBar, findsOneWidget);
      await tester.tap(summaryBar);
      await tester.pumpAndSettle();
      expect(find.byType(ListTile), findsWidgets);
      expect(tester.takeException(), isNull);
    },
  );
}
