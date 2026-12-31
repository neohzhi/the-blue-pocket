import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:the_blue_pocket/core/widgets/app_snack_bar.dart';

Widget _host() => MaterialApp(
  home: Scaffold(
    body: Builder(
      builder: (context) => Center(
        child: FilledButton(
          onPressed: () => showAppSnackBar(
            ScaffoldMessenger.of(context),
            Theme.of(context).colorScheme,
            'Map failed to load',
            actionLabel: 'Retry',
            onAction: () {},
          ),
          child: const Text('Show'),
        ),
      ),
    ),
  ),
);

void main() {
  testWidgets('actionable SnackBar stays open under accessibleNavigation', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(accessibleNavigation: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);

    await tester.pumpWidget(_host());

    await tester.tap(find.text('Show'));
    await tester.pumpAndSettle();
    expect(find.text('Map failed to load'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);

    await tester.pump(const Duration(seconds: 10));
    await tester.pumpAndSettle();
    expect(find.text('Map failed to load'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
  });

  testWidgets('actionable SnackBar auto-dismisses normally', (tester) async {
    await tester.pumpWidget(_host());

    await tester.tap(find.text('Show'));
    await tester.pumpAndSettle();
    expect(find.text('Map failed to load'), findsOneWidget);

    await tester.pump(const Duration(seconds: 7));
    await tester.pumpAndSettle();
    expect(find.text('Map failed to load'), findsNothing);
  });
}
