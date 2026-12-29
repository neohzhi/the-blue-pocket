import 'package:material_ui/material_ui.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';

import 'package:the_blue_pocket/shared/campus/poi_category.dart';
import 'package:the_blue_pocket/shared/campus/pois/poi_models.dart';

final List<PoiMarker> kangarCityPois = [
  PoiMarker(
    'place_kwsp_admin',
    Position(100.192778, 6.448611),
    PoiCategory.services,
    flutterIcon: Icons.business_rounded,
    operatingHours: [
      const PoiHours(
        startDayKey: 'poi_mon',
        endDayKey: 'poi_fri',
        openTime: TimeOfDay(hour: 8, minute: 30),
        closeTime: TimeOfDay(hour: 16, minute: 30),
      ),
    ],
  ),
  PoiMarker(
    'place_pusat_koko',
    Position(100.244797, 6.447295),
    PoiCategory.services,
    flutterIcon: Icons.house_rounded,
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
    'place_dewan_kg',
    Position(100.245422, 6.447226),
    PoiCategory.services,
    flutterIcon: Icons.account_balance_rounded,
  ),
  PoiMarker(
    'place_paintball_park',
    Position(100.245067, 6.447621),
    PoiCategory.services,
    flutterIcon: Icons.games_rounded,
  ),
  PoiMarker(
    'place_markas_palapes',
    Position(100.244426, 6.447503),
    PoiCategory.services,
    flutterIcon: Icons.shield_rounded,
  ),
  PoiMarker(
    'place_seriab_admin',
    Position(100.184167, 6.412222),
    PoiCategory.services,
    flutterIcon: Icons.admin_panel_settings_rounded,
  ),
  PoiMarker(
    'place_pssk',
    Position(100.189908, 6.437111),
    PoiCategory.services,
    flutterIcon: Icons.local_library_rounded,
  ),
  PoiMarker(
    'place_kptag',
    Position(100.163848, 6.462680),
    PoiCategory.residential,
    flutterIcon: Icons.single_bed_rounded,
  ),
  PoiMarker(
    'place_fktk',
    Position(100.233081, 6.435276),
    PoiCategory.academic,
    flutterIcon: Icons.science_rounded,
  ),
  PoiMarker(
    'place_fkta',
    Position(100.232356, 6.439114),
    PoiCategory.academic,
    flutterIcon: Icons.architecture_rounded,
  ),
  PoiMarker(
    'place_kppj_1',
    Position(100.228634, 6.445027),
    PoiCategory.academic,
  ),
  PoiMarker(
    'place_kppj_2',
    Position(100.233118, 6.435857),
    PoiCategory.academic,
  ),
  PoiMarker(
    'place_kppj_3',
    Position(100.232957, 6.439838),
    PoiCategory.academic,
  ),
];
