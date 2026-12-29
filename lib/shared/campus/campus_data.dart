import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';

import 'package:the_blue_pocket/l10n/l10n.dart';
import 'package:the_blue_pocket/shared/campus/place_id.dart';
import 'package:the_blue_pocket/shared/campus/pois/kangar_pois.dart';
import 'package:the_blue_pocket/shared/campus/pois/pauh_putra_pois.dart';
import 'package:the_blue_pocket/shared/campus/pois/poi_models.dart';
import 'package:the_blue_pocket/shared/campus/pois/simpang_empat_pois.dart';
import 'package:the_blue_pocket/shared/campus/pois/unicity_pois.dart';

export 'package:the_blue_pocket/shared/campus/place_id.dart';
export 'package:the_blue_pocket/shared/campus/pois/poi_models.dart';

String _pauhPutraName(AppLocalizations l10n) => l10n.campus_pauh_putra;
String _unicityName(AppLocalizations l10n) => l10n.campus_unicity;
String _kangarName(AppLocalizations l10n) => l10n.campus_kangar;
String _simpangEmpatName(AppLocalizations l10n) => l10n.campus_simpang_empat;

final List<Campus> campuses = [
  Campus(_pauhPutraName, Position(100.357554, 6.459464)), // 0: Main Pauh Putra
  Campus(_unicityName, Position(100.257229, 6.650264)), // 1: Unicity
  Campus(_kangarName, Position(100.233118, 6.435857)), // 2: Kangar
  Campus(_simpangEmpatName, Position(100.190855, 6.335953)), // 3: Simpang Empat
];

final Map<int, List<PoiMarker>> campusPois = {
  0: pauhPutraPois,
  1: unicityPois,
  2: kangarCityPois,
  3: simpangEmpatPois,
};

typedef PoiLookupResult = ({PoiMarker poi, int campusIndex});

/// Looks up a POI pin by [PlaceId] across every campus.
/// Returns null if no campus has a pin for the place (e.g. a general area).
PoiLookupResult? findPoiByPlace(PlaceId place) {
  for (final entry in campusPois.entries) {
    for (final poi in entry.value) {
      if (poi.place == place) {
        return (poi: poi, campusIndex: entry.key);
      }
    }
  }
  return null;
}

/// Stops whose name covers several separately-pinned buildings. Each value
/// lists the covered pins' [PlaceId]s in the order to offer them.
const Map<PlaceId, List<PlaceId>> stopPinAliases = {
  PlaceId.fktmFkte: [PlaceId.fktm, PlaceId.fkte],
  PlaceId.ikdm: [
    PlaceId.kppj1,
    PlaceId.dewanKg,
    PlaceId.kppj3,
    PlaceId.kppj2,
  ],
  PlaceId.dragonMuhibbah: [PlaceId.kppj3, PlaceId.kppj2],
};

/// Resolves a stop to every map pin it could refer to: usually one via
/// [findPoiByPlace], several for the aliases in [stopPinAliases] (e.g.
/// "IKDM"). Empty if the stop has no pin.
List<PoiLookupResult> findPoiOptionsForStop(PlaceId stopPlace) {
  final aliasPlaces = stopPinAliases[stopPlace];
  if (aliasPlaces == null) {
    final single = findPoiByPlace(stopPlace);
    return single == null ? const [] : [single];
  }

  final results = <PoiLookupResult>[];
  for (final place in aliasPlaces) {
    final match = findPoiByPlace(place);
    if (match != null) results.add(match);
  }
  return results;
}
