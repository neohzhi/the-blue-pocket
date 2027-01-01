import 'package:flutter_test/flutter_test.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart' show Position;
import 'package:material_ui/material_ui.dart';

import 'package:the_blue_pocket/features/map/widgets/poi_detail_sheet.dart';
import 'package:the_blue_pocket/shared/campus/campus_data.dart';
import 'package:the_blue_pocket/shared/campus/poi_category.dart';

import '../../support/harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'PoiDetailSheet marks place name as header and renders amenity chips',
    (tester) async {
      final handle = tester.ensureSemantics();
      try {
        final poi = PoiMarker(
          PlaceId.cafeteriaPfi2,
          Position(100.35, 6.46),
          PoiCategory.food,
          description: const [
            PoiAmenity.halal,
            PoiAmenity.dineIn,
            PoiAmenity.aircon,
          ],
        );

        await pumpApp(
          tester,
          Scaffold(
            body: PoiDetailSheet(poi: poi, onOpenInMaps: () {}),
          ),
        );

        final nameFinder = find.text('Cafeteria PFI 2');
        expect(nameFinder, findsOneWidget);
        final headerSemantics = find.ancestor(
          of: nameFinder,
          matching: find.byWidgetPredicate(
            (w) => w is Semantics && w.properties.header == true,
          ),
        );
        expect(headerSemantics, findsOneWidget);

        expect(find.textContaining(' • '), findsNothing);
        expect(find.text('Halal'), findsOneWidget);
        expect(find.text('Dine-in'), findsOneWidget);
        expect(find.text('Air conditioned'), findsOneWidget);
      } finally {
        handle.dispose();
      }
    },
  );
}
