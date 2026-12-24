import 'package:material_ui/material_ui.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';

import 'package:the_blue_pocket/shared/campus/poi_category.dart';
import 'package:the_blue_pocket/shared/campus/pois/poi_models.dart';

final List<PoiMarker> simpangEmpatPois = [
  PoiMarker(
    'place_kptaab',
    Position(100.190855, 6.335953),
    PoiCategory.residential,
    flutterIcon: Icons.single_bed_rounded,
  ),
  PoiMarker(
    'place_bus_terminal_simpang4',
    Position(100.191745, 6.335460),
    PoiCategory.services,
    flutterIcon: Icons.directions_bus_rounded,
    mapboxIcon: 'bus',
  ),
];
