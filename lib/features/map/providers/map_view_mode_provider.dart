import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:the_blue_pocket/features/map/map_constants.dart';

/// How the campus map is drawn.
///
/// * [flat]: the classic top-down 2D map. No tilt, 3D objects off.
/// * [tilted]: the 3D view. Camera tilted by [kMapPitch], 3D buildings on.
enum MapViewMode { flat, tilted }

extension MapViewModeX on MapViewMode {
  bool get isTilted => this == MapViewMode.tilted;

  /// Camera pitch, in degrees, for this mode.
  double get pitch => isTilted ? kMapPitch : 0.0;
}

class MapViewModeNotifier extends Notifier<MapViewMode> {
  static const _prefsKey = 'map_view_mode';

  @override
  MapViewMode build() => MapViewMode.tilted;

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_prefsKey);
      if (saved == null) return;

      for (final mode in MapViewMode.values) {
        if (mode.name == saved) {
          state = mode;
          return;
        }
      }
    } catch (_) {}
  }

  Future<void> setMode(MapViewMode mode) async {
    if (state == mode) return;
    state = mode;

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefsKey, mode.name);
    } catch (_) {}
  }
}

final mapViewModeProvider = NotifierProvider<MapViewModeNotifier, MapViewMode>(
  MapViewModeNotifier.new,
);
