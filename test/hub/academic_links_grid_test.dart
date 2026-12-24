import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:the_blue_pocket/features/hub/hub_links.dart';
import 'package:the_blue_pocket/features/hub/widgets/academic_grid_card.dart';
import 'package:the_blue_pocket/features/hub/widgets/academic_links_grid.dart';

import '../support/harness.dart';

Future<void> _pumpGrid(
  WidgetTester tester,
  int count, {
  double textScale = 1.0,
}) => pumpApp(
  tester,
  Scaffold(
    body: SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: AcademicLinksGrid(
        links: kAcademicLinks.take(count).toList(),
        t: (key, [params]) => key,
        onOpen: (_) {},
      ),
    ),
  ),
  textScale: textScale,
);

void main() {
  for (final count in [1, 3, 5, 7]) {
    testWidgets(
      '$count cards: the last one keeps the same width and stays left',
      (tester) async {
        await _pumpGrid(tester, count);

        final cards = find.byType(AcademicGridCard);
        expect(cards, findsNWidgets(count));

        final first = cards.at(0);
        final last = cards.at(count - 1);

        expect(tester.getSize(last).width, tester.getSize(first).width);
        // Odd counts end on the left column, directly under the first card.
        expect(tester.getTopLeft(last).dx, tester.getTopLeft(first).dx);
      },
    );
  }

  testWidgets('an even count still fills both columns', (tester) async {
    await _pumpGrid(tester, 4);

    final cards = find.byType(AcademicGridCard);
    expect(
      tester.getSize(cards.at(3)).width,
      tester.getSize(cards.at(0)).width,
    );
    expect(
      tester.getTopLeft(cards.at(3)).dx,
      tester.getTopLeft(cards.at(1)).dx,
    );
  });

  testWidgets('cards in a row still stretch to the same height at 2x text', (
    tester,
  ) async {
    await _pumpGrid(tester, 3, textScale: 2.0);

    final cards = find.byType(AcademicGridCard);
    expect(
      tester.getSize(cards.at(0)).height,
      tester.getSize(cards.at(1)).height,
    );
    expect(tester.takeException(), isNull);
  });
}
