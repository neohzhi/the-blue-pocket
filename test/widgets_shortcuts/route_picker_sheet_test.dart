import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:the_blue_pocket/features/transit/data/route_registry.dart';
import 'package:the_blue_pocket/features/widgets_shortcuts/widgets/route_picker_sheet.dart';
import 'package:the_blue_pocket/l10n/app_language.dart';
import 'package:the_blue_pocket/l10n/l10n.dart';

import '../support/harness.dart';

void main() {
  testWidgets(
    'showRoutePickerSheet builds routes lazily and returns selection',
    (tester) async {
      String? picked;
      final firstRoute = allRoutes.first;
      final firstRouteName = firstRoute.localizedName(AppLanguage.en.l10n);

      await pumpApp(
        tester,
        Builder(
          builder: (context) => ElevatedButton(
            onPressed: () async {
              picked = await showRoutePickerSheet(
                context,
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
      expect(find.text(firstRouteName), findsOneWidget);

      await tester.tap(find.text(firstRouteName));
      await tester.pumpAndSettle();

      expect(picked, equals(firstRoute.id));
    },
  );
}
