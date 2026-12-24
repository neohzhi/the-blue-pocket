import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:the_blue_pocket/core/widgets/glass/glass_overlays.dart';

void main() {
  testWidgets(
    'onDismissStart fires once as the sheet starts leaving, not after it is gone',
    (tester) async {
      var calls = 0;

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () => showGlassModalBottomSheet<void>(
                    context: context,
                    onDismissStart: () => calls++,
                    builder: (_) =>
                        const SizedBox(height: 120, child: Text('sheet')),
                  ),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(find.text('sheet'), findsOneWidget);
      expect(calls, 0, reason: 'opening must not count as dismissing');

      // Tap the scrim, well clear of the bottom-aligned sheet.
      await tester.tapAt(const Offset(10, 10));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(calls, 1);
      expect(
        find.text('sheet'),
        findsOneWidget,
        reason: 'the sheet is still sliding away when the callback fires',
      );

      await tester.pumpAndSettle();
      expect(find.text('sheet'), findsNothing);
      expect(calls, 1, reason: 'must fire once per dismissal');
    },
  );
}
