import 'package:material_ui/material_ui.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';

import 'package:the_blue_pocket/shared/campus/place_id.dart';
import 'package:the_blue_pocket/shared/campus/poi_category.dart';
import 'package:the_blue_pocket/shared/campus/pois/poi_models.dart';

final List<PoiMarker> pauhPutraPois = [
  PoiMarker(
    PlaceId.busTerminalPauh,
    Position(100.360534, 6.460660),
    PoiCategory.services,
    flutterIcon: Icons.directions_bus_rounded,
    mapboxIcon: 'bus',
  ),
  PoiMarker(
    PlaceId.dk,
    Position(100.356899, 6.458462),
    PoiCategory.academic,
    flutterIcon: Icons.school_rounded,
  ),
  PoiMarker(
    PlaceId.dewanIlmu,
    Position(100.346707, 6.460199),
    PoiCategory.services,
    flutterIcon: Icons.account_balance_rounded,
  ),
  PoiMarker(
    PlaceId.canselori,
    Position(100.355886, 6.462843),
    PoiCategory.services,
    flutterIcon: Icons.corporate_fare_rounded,
  ),
  PoiMarker(
    PlaceId.ptsfp,
    Position(100.349936, 6.461116),
    PoiCategory.services,
    flutterIcon: Icons.local_library_rounded,
    operatingHours: [
      const PoiHours(
        startDay: PoiDay.mon,
        endDay: PoiDay.fri,
        openTime: TimeOfDay(hour: 8, minute: 30),
        closeTime: TimeOfDay(hour: 19, minute: 0),
      ),
      const PoiHours(
        startDay: PoiDay.sat,
        endDay: PoiDay.sun,
        openTime: TimeOfDay(hour: 8, minute: 30),
        closeTime: TimeOfDay(hour: 17, minute: 0),
      ),
    ],
  ),
  PoiMarker(
    PlaceId.dewanTuankuCanselor,
    Position(100.358305, 6.458163),
    PoiCategory.services,
    flutterIcon: Icons.event_seat_rounded,
  ),
  PoiMarker(
    PlaceId.studentAffairs,
    Position(100.356674, 6.461515),
    PoiCategory.services,
    flutterIcon: Icons.groups_rounded,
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
    PlaceId.bumita,
    Position(100.344459, 6.459943),
    PoiCategory.residential,
    flutterIcon: Icons.single_bed_rounded,
  ),
  PoiMarker(
    PlaceId.pfi1,
    Position(100.359174, 6.461249),
    PoiCategory.residential,
    flutterIcon: Icons.single_bed_rounded,
  ),
  PoiMarker(
    PlaceId.pfi2,
    Position(100.358562, 6.460167),
    PoiCategory.residential,
    flutterIcon: Icons.single_bed_rounded,
  ),
  PoiMarker(
    PlaceId.irc,
    Position(100.337057, 6.454807),
    PoiCategory.residential,
    flutterIcon: Icons.single_bed_rounded,
  ),
  PoiMarker(
    PlaceId.fkc,
    Position(100.353220, 6.458803),
    PoiCategory.academic,
    flutterIcon: Icons.computer_rounded,
  ),
  PoiMarker(
    PlaceId.imk,
    Position(100.348992, 6.458821),
    PoiCategory.academic,
    flutterIcon: Icons.psychology_rounded,
  ),
  PoiMarker(
    PlaceId.fktm,
    Position(100.351825, 6.461499),
    PoiCategory.academic,
    flutterIcon: Icons.precision_manufacturing_rounded,
  ),
  PoiMarker(
    PlaceId.fkte,
    Position(100.353584, 6.461030),
    PoiCategory.academic,
    flutterIcon: Icons.electrical_services_rounded,
  ),
  PoiMarker(
    PlaceId.fkten,
    Position(100.351074, 6.459496),
    PoiCategory.academic,
    flutterIcon: Icons.bolt_rounded,
  ),
  PoiMarker(
    PlaceId.pku,
    Position(100.356631, 6.460316),
    PoiCategory.services,
    flutterIcon: Icons.local_hospital_rounded,
    mapboxIcon: 'hospital',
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
    PlaceId.richiamoCoffee,
    Position(100.350425, 6.459271),
    PoiCategory.food,
    flutterIcon: Icons.coffee_rounded,
    mapboxIcon: 'coffee',
    operatingHours: [
      const PoiHours(
        startDay: PoiDay.mon,
        endDay: PoiDay.fri,
        openTime: TimeOfDay(hour: 9, minute: 0),
        closeTime: TimeOfDay(hour: 18, minute: 0),
      ),
    ],
    description: [
      PoiAmenity.dineIn,
      PoiAmenity.takeaway,
      PoiAmenity.halal,
      PoiAmenity.aircon,
    ],
  ),
  PoiMarker(
    PlaceId.summerCafe,
    Position(100.352721, 6.462368),
    PoiCategory.food,
    flutterIcon: Icons.flatware_rounded,
    operatingHours: [
      const PoiHours(
        startDay: PoiDay.mon,
        endDay: PoiDay.fri,
        openTime: TimeOfDay(hour: 8, minute: 0),
        closeTime: TimeOfDay(hour: 17, minute: 0),
      ),
    ],
    description: [PoiAmenity.dineIn, PoiAmenity.takeaway, PoiAmenity.halal],
  ),
  PoiMarker(
    PlaceId.cafeteriaPfi2,
    Position(100.359861, 6.459884),
    PoiCategory.food,
    flutterIcon: Icons.restaurant_rounded,
    operatingHours: [
      const PoiHours(
        startDay: PoiDay.mon,
        endDay: PoiDay.sun,
        openTime: TimeOfDay(hour: 8, minute: 0),
        closeTime: TimeOfDay(hour: 20, minute: 0),
        approximate: true,
      ),
    ],
    description: [PoiAmenity.dineIn, PoiAmenity.takeaway, PoiAmenity.halal],
  ),
  PoiMarker(
    PlaceId.heAndSheCoffee,
    Position(100.350132, 6.460793),
    PoiCategory.food,
    flutterIcon: Icons.coffee_rounded,
    mapboxIcon: 'coffee',
    operatingHours: [
      const PoiHours(
        startDay: PoiDay.mon,
        endDay: PoiDay.sat,
        openTime: TimeOfDay(hour: 9, minute: 0),
        closeTime: TimeOfDay(hour: 18, minute: 0),
      ),
    ],
    description: [
      PoiAmenity.dineIn,
      PoiAmenity.takeaway,
      PoiAmenity.halal,
      PoiAmenity.aircon,
    ],
  ),
  PoiMarker(
    PlaceId.tasikAlumni,
    Position(100.348166, 6.457726),
    PoiCategory.services,
    flutterIcon: Icons.pool_rounded,
    mapboxIcon: 'tree',
  ),
  PoiMarker(
    PlaceId.humanDevCenter,
    Position(100.350607, 6.458453),
    PoiCategory.services,
    flutterIcon: Icons.psychology_rounded,
  ),
  PoiMarker(
    PlaceId.pasarPauh,
    Position(100.360692, 6.461256),
    PoiCategory.food,
    operatingHours: [
      const PoiHours(
        startDay: PoiDay.mon,
        openTime: TimeOfDay(hour: 16, minute: 0),
        closeTime: TimeOfDay(hour: 21, minute: 0),
      ),
    ],
    description: [PoiAmenity.dineIn, PoiAmenity.takeaway, PoiAmenity.halal],
  ),
];
