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

// Pin sizes. The pin image is 64 px tall, so 0.62 is about 40 dp tall and 26 dp
// wide, close to the standard map marker, with a glyph big enough to read.
// The selected pin rests 1.3x bigger and overshoots by ~12% on the way there.
const double kBaseIconSize = 0.62;
const double kActivePeakSize = 0.92;
const double kActiveRestSize = 0.80;

/// Length of each half of the selected-pin pop (grow, then settle), in ms.
const int kPinPopMs = 140;

/// Fade length for the selected pin. Short, so it reads as a pop and not a
/// slow fade-in over the pin underneath.
const int kPinFadeMs = 160;

/// How far from a tap, in logical px, a pin still counts as tapped. The pin is
/// only ~26 dp wide, below the 48 dp touch target Android recommends.
const double kPinTapRadius = 24.0;

/// Camera and sheet timing for opening a place from the map. The camera eases
/// for exactly as long as the sheet slides, so the pin and the sheet arrive
/// (and leave) together instead of the pin drifting after the sheet stops.
const int kSheetOpenMs = 320;
const int kSheetCloseMs = 220;
const int kPoiFlyMs = kSheetOpenMs;
const double kPoiTapZoom = 17.5;
const double kSheetHeightGuess = 0.42; // of screen height, until measured
const double kSheetHeightTolerance = 24.0;
const double kPoiSheetScrimAlpha = 0.14;

/// Android only. Renders the map as a texture, so Flutter widgets that
/// animate over it (the place sheet, the search bar) don't stall the map.
/// Set to false to go back to the plugin default if the map misbehaves.
const bool kAndroidMapTextureMode = true;

/// Camera tilt for the 3D campus view and for follow mode.
const double kMapPitch = 45.0;

/// Highest zoom used when centring on, or following, the user. Matches the
/// map's own maximum.
const double kFollowMaxZoom = 18.0;

/// Finger travel (logical px) before a touch counts as the user moving the map.
const double kUserGestureSlop = 10.0;

/// Largest finger travel, in logical pixels, that still counts as a tap on
/// the map (see [MapTapTracker]).
const double kMapTapSlop = 10.0;

/// Gap between the screen bottom (above the safe area / nav bar) and the
/// locate button. The compass is stacked above it, so both read this.
const double kLocateButtonBottomOffset = 16.0;

/// Breathing room between the locate button and the compass above it.
const double kCompassGapAboveLocateButton = 12.0;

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
