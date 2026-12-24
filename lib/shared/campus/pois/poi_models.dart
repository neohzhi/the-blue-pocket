import 'package:material_ui/material_ui.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';

import 'package:the_blue_pocket/shared/campus/poi_category.dart';

class PoiHours {
  final String startDayKey;
  final String? endDayKey;
  final String timeString;

  const PoiHours({
    required this.startDayKey,
    this.endDayKey,
    required this.timeString,
  });
}

class Campus {
  final String nameKey;
  final Position center;
  final double zoom;

  const Campus(this.nameKey, this.center) : zoom = 16.5;
}

class PoiMarker {
  final String labelKey;
  final Position position;
  final PoiCategory category;
  final String? imageAsset;
  final String? mapboxIcon;
  final IconData? flutterIcon;
  final List<PoiHours>? operatingHours;
  final List<String>? description;

  const PoiMarker(
    this.labelKey,
    this.position,
    this.category, {
    this.imageAsset,
    this.mapboxIcon,
    this.flutterIcon,
    this.operatingHours,
    this.description,
  });
}
