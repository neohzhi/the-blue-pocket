import 'package:material_ui/material_ui.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';

import 'package:the_blue_pocket/shared/campus/place_id.dart';
import 'package:the_blue_pocket/shared/campus/poi_category.dart';
import 'package:the_blue_pocket/shared/campus/pois/poi_models.dart';

final List<PoiMarker> unicityPois = [
  PoiMarker(
    PlaceId.unicityFitness,
    Position(100.257229, 6.650264),
    PoiCategory.services,
    flutterIcon: Icons.sports_gymnastics_rounded,
    operatingHours: [
      const PoiHours(
        startDay: PoiDay.mon,
        endDay: PoiDay.sat,
        openTime: TimeOfDay(hour: 15, minute: 0),
        closeTime: TimeOfDay(hour: 23, minute: 0),
      ),
    ],
  ),
  PoiMarker(
    PlaceId.kpua,
    Position(100.256698, 6.649105),
    PoiCategory.residential,
    flutterIcon: Icons.single_bed_rounded,
  ),
  PoiMarker(
    PlaceId.insat,
    Position(100.260919, 6.652650),
    PoiCategory.academic,
    flutterIcon: Icons.agriculture_rounded,
    operatingHours: [
      const PoiHours(
        startDay: PoiDay.mon,
        endDay: PoiDay.fri,
        openTime: TimeOfDay(hour: 8, minute: 0),
        closeTime: TimeOfDay(hour: 17, minute: 0),
      ),
    ],
  ),
  PoiMarker(
    PlaceId.fpk,
    Position(100.256537, 6.649681),
    PoiCategory.academic,
    flutterIcon: Icons.school_rounded,
  ),
];
