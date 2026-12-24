import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';

import 'package:the_blue_pocket/shared/campus/pois/kangar_pois.dart';
import 'package:the_blue_pocket/shared/campus/pois/pauh_putra_pois.dart';
import 'package:the_blue_pocket/shared/campus/pois/poi_models.dart';
import 'package:the_blue_pocket/shared/campus/pois/simpang_empat_pois.dart';
import 'package:the_blue_pocket/shared/campus/pois/unicity_pois.dart';

export 'package:the_blue_pocket/shared/campus/pois/poi_models.dart';

final List<Campus> campuses = [
  Campus(
    'campus_pauh_putra',
    Position(100.357554, 6.459464),
  ), // 0: Main Pauh Putra
  Campus('campus_unicity', Position(100.257229, 6.650264)), // 1: Unicity
  Campus('campus_kangar', Position(100.233118, 6.435857)), // 2: Kangar
  Campus(
    'campus_simpang_empat',
    Position(100.190855, 6.335953),
  ), // 3: Simpang Empat
];

final Map<int, List<PoiMarker>> campusPois = {
  0: pauhPutraPois,
  1: unicityPois,
  2: kangarCityPois,
  3: simpangEmpatPois,
};

typedef PoiLookupResult = ({PoiMarker poi, int campusIndex});

/// Looks up a POI pin by translation key across every campus. Route stops
/// ([RouteStop.nameKey]) and POI markers ([PoiMarker.labelKey]) share the
/// `place_*` key convention, so a stop resolves to its map pin by key alone.
/// Returns null if no campus has a pin for the key (e.g. a general area).
PoiLookupResult? findPoiByLabelKey(String labelKey) {
  for (final entry in campusPois.entries) {
    for (final poi in entry.value) {
      if (poi.labelKey == labelKey) {
        return (poi: poi, campusIndex: entry.key);
      }
    }
  }
  return null;
}

/// Stops whose name covers several separately-pinned buildings. Each value
/// lists the covered pins' [PoiMarker.labelKey]s in the order to offer them.
/// Keep in sync with the matching `place_*` stop translation (e.g.
/// `place_fktm_fkte`).
final Map<String, List<String>> stopPinAliases = {
  'place_fktm_fkte': ['place_fktm', 'place_fkte'],
  'place_ikdm': [
    'place_kppj_1',
    'place_dewan_kg',
    'place_kppj_3',
    'place_kppj_2',
  ],
  'place_dragon_muhibbah': ['place_kppj_3', 'place_kppj_2'],
};

/// Resolves a stop to every map pin it could refer to: usually one via
/// [findPoiByLabelKey], several for the aliases in [stopPinAliases] (e.g.
/// "IKDM"). Empty if the stop has no pin.
List<PoiLookupResult> findPoiOptionsForStop(String stopNameKey) {
  final aliasKeys = stopPinAliases[stopNameKey];
  if (aliasKeys == null) {
    final single = findPoiByLabelKey(stopNameKey);
    return single == null ? const [] : [single];
  }

  final results = <PoiLookupResult>[];
  for (final key in aliasKeys) {
    final match = findPoiByLabelKey(key);
    if (match != null) results.add(match);
  }
  return results;
}
