import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:the_blue_pocket/shared/campus/pois/poi_models.dart';

class MapFocusRequest {
  final PoiMarker poi;
  final int campusIndex;

  /// Distinguishes back-to-back requests for the same POI so the state always
  /// changes and MapScreen's listener fires every time.
  final int requestId;

  const MapFocusRequest({
    required this.poi,
    required this.campusIndex,
    required this.requestId,
  });
}

class MapFocusNotifier extends Notifier<MapFocusRequest?> {
  int _nextId = 0;

  @override
  MapFocusRequest? build() => null;

  void request(PoiMarker poi, int campusIndex) {
    _nextId += 1;
    state = MapFocusRequest(
      poi: poi,
      campusIndex: campusIndex,
      requestId: _nextId,
    );
  }

  /// Marks the request as handled so an unrelated rebuild doesn't re-trigger
  /// it.
  void consume() {
    state = null;
  }
}

final mapFocusProvider = NotifierProvider<MapFocusNotifier, MapFocusRequest?>(
  MapFocusNotifier.new,
);
