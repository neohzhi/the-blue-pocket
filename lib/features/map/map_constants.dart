import 'package:flutter/foundation.dart' show kReleaseMode;

const String kCustomStyleLight =
    'mapbox://styles/neohkaizhi/cms1evp8s00p801qxhxwk5ert';
const String kCustomStyleDark =
    'mapbox://styles/neohkaizhi/cms1f0cek00qo01qz2ylwf4at';

const String kSourceActivePin = 'active-pin-source';
const String kLayerActivePin = 'active-pin-layer';
const String kSourceCampusPois = 'campus-pois';
const String kLayerCampusPoi = 'campus-poi-layer';

const String kEmptyFeatureCollection =
    '{"type":"FeatureCollection","features":[]}';

const double kBaseIconSize = 0.5;
const double kActivePeakSize = 0.90;
const double kActiveRestSize = 0.75;

/// Camera tilt for the 3D campus view and for follow mode.
const double kMapPitch = 45.0;

/// Highest zoom used when centring on, or following, the user. Matches the
/// map's own maximum.
const double kFollowMaxZoom = 18.0;

/// Finger travel (logical px) before a touch counts as the user moving the map.
const double kUserGestureSlop = 10.0;

const double kSearchBarTopOffset = 12.0;
const double kSearchBarCollapsedHeight = 52.0;

// TEMPORARY: while true, the map can leave the campus and any real location
// counts as "on campus", so the location arrow can be tested from anywhere.
// Release builds always enforce the bounds, whatever this says. Set it to
// false (or delete it and its two uses in map_screen.dart) when testing ends.
const bool _kIgnoreBoundsWhileTesting = false;
const bool kIgnoreCampusBounds = !kReleaseMode && _kIgnoreBoundsWhileTesting;

const ({double swLng, double swLat, double neLng, double neLat}) kCampusBounds =
    (swLng: 100.10, swLat: 6.30, neLng: 100.45, neLat: 6.72);
