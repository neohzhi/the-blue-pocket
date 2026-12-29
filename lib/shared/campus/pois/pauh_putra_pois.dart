import 'package:material_ui/material_ui.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';

import 'package:the_blue_pocket/shared/campus/poi_category.dart';
import 'package:the_blue_pocket/shared/campus/pois/poi_models.dart';

final List<PoiMarker> pauhPutraPois = [
  PoiMarker(
    'place_bus_terminal_pauh',
    Position(100.360534, 6.460660),
    PoiCategory.services,
    flutterIcon: Icons.directions_bus_rounded,
    mapboxIcon: 'bus',
  ),
  PoiMarker(
    'place_dk',
    Position(100.356899, 6.458462),
    PoiCategory.academic,
    flutterIcon: Icons.school_rounded,
  ),
  PoiMarker(
    'place_dewan_ilmu',
    Position(100.346707, 6.460199),
    PoiCategory.services,
    flutterIcon: Icons.account_balance_rounded,
  ),
  PoiMarker(
    'place_canselori',
    Position(100.355886, 6.462843),
    PoiCategory.services,
    flutterIcon: Icons.corporate_fare_rounded,
  ),
  PoiMarker(
    'place_ptsfp',
    Position(100.349936, 6.461116),
    PoiCategory.services,
    flutterIcon: Icons.local_library_rounded,
    operatingHours: [
      const PoiHours(
        startDayKey: 'poi_mon',
        endDayKey: 'poi_fri',
        openTime: TimeOfDay(hour: 8, minute: 30),
        closeTime: TimeOfDay(hour: 19, minute: 0),
      ),
      const PoiHours(
        startDayKey: 'poi_sat',
        endDayKey: 'poi_sun',
        openTime: TimeOfDay(hour: 8, minute: 30),
        closeTime: TimeOfDay(hour: 17, minute: 0),
      ),
    ],
  ),
  PoiMarker(
    'place_dewan_tuanku_canselor',
    Position(100.358305, 6.458163),
    PoiCategory.services,
    flutterIcon: Icons.event_seat_rounded,
  ),
  PoiMarker(
    'place_student_affairs',
    Position(100.356674, 6.461515),
    PoiCategory.services,
    flutterIcon: Icons.groups_rounded,
    operatingHours: [
      const PoiHours(
        startDayKey: 'poi_mon',
        endDayKey: 'poi_fri',
        openTime: TimeOfDay(hour: 8, minute: 0),
        closeTime: TimeOfDay(hour: 17, minute: 0),
      ),
    ],
  ),
  PoiMarker(
    'place_bumita',
    Position(100.344459, 6.459943),
    PoiCategory.residential,
    flutterIcon: Icons.single_bed_rounded,
  ),
  PoiMarker(
    'place_pfi_1',
    Position(100.359174, 6.461249),
    PoiCategory.residential,
    flutterIcon: Icons.single_bed_rounded,
  ),
  PoiMarker(
    'place_pfi_2',
    Position(100.358562, 6.460167),
    PoiCategory.residential,
    flutterIcon: Icons.single_bed_rounded,
  ),
  PoiMarker(
    'place_irc',
    Position(100.337057, 6.454807),
    PoiCategory.residential,
    flutterIcon: Icons.single_bed_rounded,
  ),
  PoiMarker(
    'place_fkc',
    Position(100.353220, 6.458803),
    PoiCategory.academic,
    flutterIcon: Icons.computer_rounded,
  ),
  PoiMarker(
    'place_imk',
    Position(100.348992, 6.458821),
    PoiCategory.academic,
    flutterIcon: Icons.psychology_rounded,
  ),
  PoiMarker(
    'place_fktm',
    Position(100.351825, 6.461499),
    PoiCategory.academic,
    flutterIcon: Icons.precision_manufacturing_rounded,
  ),
  PoiMarker(
    'place_fkte',
    Position(100.353584, 6.461030),
    PoiCategory.academic,
    flutterIcon: Icons.electrical_services_rounded,
  ),
  PoiMarker(
    'place_fkten',
    Position(100.351074, 6.459496),
    PoiCategory.academic,
    flutterIcon: Icons.bolt_rounded,
  ),
  PoiMarker(
    'place_pku',
    Position(100.356631, 6.460316),
    PoiCategory.services,
    flutterIcon: Icons.local_hospital_rounded,
    mapboxIcon: 'hospital',
    operatingHours: [
      const PoiHours(
        startDayKey: 'poi_mon',
        endDayKey: 'poi_fri',
        openTime: TimeOfDay(hour: 8, minute: 0),
        closeTime: TimeOfDay(hour: 17, minute: 0),
      ),
    ],
  ),
  PoiMarker(
    'place_richiamo_coffee',
    Position(100.350425, 6.459271),
    PoiCategory.food,
    flutterIcon: Icons.coffee_rounded,
    mapboxIcon: 'coffee',
    operatingHours: [
      const PoiHours(
        startDayKey: 'poi_mon',
        endDayKey: 'poi_fri',
        openTime: TimeOfDay(hour: 9, minute: 0),
        closeTime: TimeOfDay(hour: 18, minute: 0),
      ),
    ],
    description: [
      'poi_desc_dine_in',
      'poi_desc_takeaway',
      'poi_desc_halal',
      'poi_desc_aircon',
    ],
  ),
  PoiMarker(
    'place_summer_cafe',
    Position(100.352721, 6.462368),
    PoiCategory.food,
    flutterIcon: Icons.flatware_rounded,
    operatingHours: [
      const PoiHours(
        startDayKey: 'poi_mon',
        endDayKey: 'poi_fri',
        openTime: TimeOfDay(hour: 8, minute: 0),
        closeTime: TimeOfDay(hour: 17, minute: 0),
      ),
    ],
    description: ['poi_desc_dine_in', 'poi_desc_takeaway', 'poi_desc_halal'],
  ),
  PoiMarker(
    'place_cafeteria_pfi_2',
    Position(100.359861, 6.459884),
    PoiCategory.food,
    flutterIcon: Icons.restaurant_rounded,
    operatingHours: [
      const PoiHours(
        startDayKey: 'poi_mon',
        endDayKey: 'poi_sun',
        openTime: TimeOfDay(hour: 8, minute: 0),
        closeTime: TimeOfDay(hour: 20, minute: 0),
        approximate: true,
      ),
    ],
    description: ['poi_desc_dine_in', 'poi_desc_takeaway', 'poi_desc_halal'],
  ),
  PoiMarker(
    'place_he_and_she_coffee',
    Position(100.350132, 6.460793),
    PoiCategory.food,
    flutterIcon: Icons.coffee_rounded,
    mapboxIcon: 'coffee',
    operatingHours: [
      const PoiHours(
        startDayKey: 'poi_mon',
        endDayKey: 'poi_sat',
        openTime: TimeOfDay(hour: 9, minute: 0),
        closeTime: TimeOfDay(hour: 18, minute: 0),
      ),
    ],
    description: [
      'poi_desc_dine_in',
      'poi_desc_takeaway',
      'poi_desc_halal',
      'poi_desc_aircon',
    ],
  ),
  PoiMarker(
    'place_tasik_alumni',
    Position(100.348166, 6.457726),
    PoiCategory.services,
    flutterIcon: Icons.pool_rounded,
    mapboxIcon: 'tree',
  ),
  PoiMarker(
    'place_human_dev_center',
    Position(100.350607, 6.458453),
    PoiCategory.services,
    flutterIcon: Icons.psychology_rounded,
  ),
  PoiMarker(
    'place_pasar_pauh',
    Position(100.360692, 6.461256),
    PoiCategory.food,
    operatingHours: [
      const PoiHours(
        startDayKey: 'poi_mon',
        openTime: TimeOfDay(hour: 16, minute: 0),
        closeTime: TimeOfDay(hour: 21, minute: 0),
      ),
    ],
    description: ['poi_desc_dine_in', 'poi_desc_takeaway', 'poi_desc_halal'],
  ),
];
