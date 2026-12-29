import 'package:material_ui/material_ui.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';

import 'package:the_blue_pocket/l10n/l10n.dart';
import 'package:the_blue_pocket/shared/campus/place_id.dart';
import 'package:the_blue_pocket/shared/campus/poi_category.dart';
import 'package:the_blue_pocket/shared/campus/time_format.dart';

enum PoiDay {
  mon,
  tue,
  wed,
  thu,
  fri,
  sat,
  sun;

  String localizedLabel(AppLocalizations l10n) => switch (this) {
    PoiDay.mon => l10n.poi_mon,
    PoiDay.tue => l10n.poi_tue,
    PoiDay.wed => l10n.poi_wed,
    PoiDay.thu => l10n.poi_thu,
    PoiDay.fri => l10n.poi_fri,
    PoiDay.sat => l10n.poi_sat,
    PoiDay.sun => l10n.poi_sun,
  };
}

enum PoiAmenity {
  dineIn,
  takeaway,
  halal,
  aircon;

  String localizedLabel(AppLocalizations l10n) => switch (this) {
    PoiAmenity.dineIn => l10n.poi_desc_dine_in,
    PoiAmenity.takeaway => l10n.poi_desc_takeaway,
    PoiAmenity.halal => l10n.poi_desc_halal,
    PoiAmenity.aircon => l10n.poi_desc_aircon,
  };
}

class PoiHours {
  final PoiDay startDay;
  final PoiDay? endDay;
  final TimeOfDay openTime;
  final TimeOfDay closeTime;
  final bool approximate;

  const PoiHours({
    required this.startDay,
    this.endDay,
    required this.openTime,
    required this.closeTime,
    this.approximate = false,
  });

  /// Formats the opening-closing window using the active locale and 12/24h setting.
  String formatTimeRange(BuildContext context) {
    final range =
        '${formatTimeLocalized(context, openTime)} – ${formatTimeLocalized(context, closeTime)}';
    return approximate ? '~ $range ~' : range;
  }
}

class Campus {
  final L10nText name;
  final Position center;
  final double zoom;

  const Campus(this.name, this.center) : zoom = 16.5;

  String localizedName(AppLocalizations l10n) => name(l10n);
}

class PoiMarker {
  final PlaceId place;
  final Position position;
  final PoiCategory category;
  final String? imageAsset;
  final String? mapboxIcon;
  final IconData? flutterIcon;
  final List<PoiHours>? operatingHours;
  final List<PoiAmenity>? description;

  const PoiMarker(
    this.place,
    this.position,
    this.category, {
    this.imageAsset,
    this.mapboxIcon,
    this.flutterIcon,
    this.operatingHours,
    this.description,
  });

  String localizedLabel(AppLocalizations l10n) => place.localizedName(l10n);
}
