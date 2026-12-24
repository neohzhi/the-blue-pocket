import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:the_blue_pocket/features/transit/data/route_registry.dart';
import 'package:the_blue_pocket/features/widgets_shortcuts/widgets/route_picker_sheet.dart';

import '../support/harness.dart';

void main() {
  testWidgets(
    'showRoutePickerSheet builds routes lazily and returns selection',
    (tester) async {
      String? picked;
      final firstRoute = allRoutes.first;

      await pumpApp(
        tester,
        Builder(
          builder: (context) => ElevatedButton(
            onPressed: () async {
              picked = await showRoutePickerSheet(
                context,
                t: (key, [params]) => key,
                selectedRouteId: firstRoute.id,
              );
            },
            child: const Text('Open'),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      expect(find.byType(ListView), findsOneWidget);
      expect(find.text(firstRoute.nameKey), findsOneWidget);

      await tester.tap(find.text(firstRoute.nameKey));
      await tester.pumpAndSettle();

      expect(picked, equals(firstRoute.id));
    },
  );
}
