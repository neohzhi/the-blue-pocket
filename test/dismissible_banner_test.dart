import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:the_blue_pocket/core/widgets/dismissible_banner.dart';
import 'package:the_blue_pocket/features/hub/widgets/secure_banner.dart';

import 'support/harness.dart';

Widget _page(Widget banner) => Scaffold(body: ListView(children: [banner]));

void main() {
  testWidgets('PersistentBanner shows, dismisses, and remembers', (
    tester,
  ) async {
    await pumpApp(
      tester,
      _page(
        const PersistentBanner(
          prefsKey: 'test_banner',
          message: 'A short note.',
          dismissLabel: 'Dismiss',
          padding: EdgeInsets.fromLTRB(16, 0, 16, 20),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('A short note.'), findsOneWidget);

    await tester.tap(find.byTooltip('Dismiss'));
    await tester.pump();

    expect(find.text('A short note.'), findsNothing);
    // A dismissed banner leaves no gap behind, padding included.
    expect(
      tester.getSize(find.byType(PersistentBanner, skipOffstage: false)).height,
      0,
    );

    final prefs = await tester.runAsync(SharedPreferences.getInstance);
    expect(prefs!.getBool('test_banner'), isTrue);
  });

  testWidgets('the Hub banner is the shared banner', (tester) async {
    await pumpApp(
      tester,
      _page(
        SecureBanner(
          message: 'Links open securely.',
          dismissLabel: 'Dismiss',
          onDismiss: () {},
        ),
      ),
    );

    expect(
      find.descendant(
        of: find.byType(SecureBanner),
        matching: find.byType(DismissibleBanner),
      ),
      findsOneWidget,
    );
  });

  testWidgets('even a one-line note is tall enough for its close button', (
    tester,
  ) async {
    await pumpApp(
      tester,
      _page(
        DismissibleBanner(
          message: 'Hi',
          dismissLabel: 'Dismiss',
          onDismiss: () {},
        ),
      ),
    );

    expect(
      tester.getSize(find.byType(DismissibleBanner)).height,
      greaterThanOrEqualTo(48),
    );
  });

  for (final scale in kTextScales) {
    testWidgets('meets tap-target and label guidelines at ${scale}x', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpApp(
        tester,
        _page(
          DismissibleBanner(
            message:
                'Press and hold a row to drag it, or use the arrow buttons.',
            dismissLabel: 'Dismiss',
            onDismiss: () {},
          ),
        ),
        textScale: scale,
      );

      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      expect(tester.takeException(), isNull);
      handle.dispose();
    });
  }
}
