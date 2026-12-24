import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:the_blue_pocket/core/widgets/dismissible_banner.dart';
import 'package:the_blue_pocket/features/hub/widgets/secure_banner.dart';

import 'support/harness.dart';

Widget _page(Widget banner) => Scaffold(body: ListView(children: [banner]));

void main() {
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
