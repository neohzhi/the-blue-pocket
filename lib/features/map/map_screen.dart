import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform;
import 'package:flutter/services.dart' show HapticFeedback;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/semantics.dart' show SemanticsService;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart' as geo;
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart' hide Size;
import 'package:url_launcher/url_launcher.dart' as launcher;

import 'package:the_blue_pocket/core/utils/app_settings.dart';
import 'package:the_blue_pocket/core/utils/text_scale.dart';
import 'package:the_blue_pocket/core/widgets/app_snack_bar.dart';
import 'package:the_blue_pocket/core/widgets/glass/glass_card.dart';
import 'package:the_blue_pocket/core/widgets/glass/glass_overlays.dart';
import 'package:the_blue_pocket/features/map/locate_mode.dart';
import 'package:the_blue_pocket/features/map/map_constants.dart';
import 'package:the_blue_pocket/features/map/map_tap_tracker.dart';
import 'package:the_blue_pocket/features/map/providers/map_view_mode_provider.dart';
import 'package:the_blue_pocket/features/map/services/location_puck_image.dart';
import 'package:the_blue_pocket/features/map/widgets/center_on_me_button.dart';
import 'package:the_blue_pocket/features/map/widgets/map_search_bar.dart';
import 'package:the_blue_pocket/features/map/widgets/poi_detail_sheet.dart';
import 'package:the_blue_pocket/l10n/l10n.dart';
import 'package:the_blue_pocket/shared/campus/campus_data.dart';
import 'package:the_blue_pocket/shared/campus/campus_provider.dart';
import 'package:the_blue_pocket/shared/campus/poi_filter_provider.dart';
import 'package:the_blue_pocket/shared/navigation/active_tab_provider.dart';
import 'package:the_blue_pocket/shared/navigation/map_focus_provider.dart';

class MapScreen extends ConsumerStatefulWidget {
  const MapScreen({super.key});

  @override
  ConsumerState<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends ConsumerState<MapScreen>
    with WidgetsBindingObserver {
  MapboxMap? _mapboxMap;
  String? _currentStyleUri;
  Timer? _filterDebounceTimer;
  Timer? _popAnimationTimer;
  Timer? _hidePinTimer;
  PoiMarker? _activeSearchPoi;

  final ValueNotifier<bool> _isLocating = ValueNotifier(false);
  final ValueNotifier<LocateMode> _locateMode = ValueNotifier(LocateMode.idle);
  final ViewportController _viewportController = ViewportController();
  StreamSubscription<geo.ServiceStatus>? _serviceStatusSub;

  /// Blocks overlapping taps while a mode change is still being set up.
  bool _modeBusy = false;

  /// Incremented on every cancel/tab-leave/campus-change/pan so stale async
  /// locate/follow calls cannot hijack the camera or show feedback off-tab.
  int _locateGeneration = 0;

  final ValueNotifier<bool> _styleLoadedNotifier = ValueNotifier(false);
  final ValueNotifier<bool> _mapLoadFailedNotifier = ValueNotifier(false);

  bool get _styleLoaded => _styleLoadedNotifier.value;
  set _styleLoaded(bool value) => _styleLoadedNotifier.value = value;

  bool get _mapLoadFailed => _mapLoadFailedNotifier.value;
  set _mapLoadFailed(bool value) => _mapLoadFailedNotifier.value = value;

  bool _tapInFlight = false;
  bool _isPoiSheetOpen = false;

  final GlobalKey<MapSearchBarState> _searchBarKey =
      GlobalKey<MapSearchBarState>();

  /// Measured height of the idle search bar + quick chips header for accurate
  /// POI centering above the bottom sheet. Held in a notifier so updating it
  /// never rebuilds [MapWidget] before the native map finishes creating.
  final ValueNotifier<double> _searchHeaderHeight = ValueNotifier(
    kSearchBarCollapsedHeight + kQuickChipsHeight,
  );

  /// Whether follow mode turns the map with the heading. Fixed per follow
  /// session, because it depends on the reduce-motion setting at the time.
  bool _followRotates = true;

  /// Height of the place sheet the last time it was measured. The camera uses
  /// it as its first guess, so it can start moving before the sheet exists.
  double? _lastSheetHeight;

  /// Camera pitch for the chosen 2D/3D view.
  double get _pitch => ref.read(mapViewModeProvider).pitch;

  final Map<String, PoiMarker> _annotationToPoiMap = {};

  bool get _isMapVisibleAndForeground {
    if (!mounted) return false;
    if (ref.read(activeTabProvider) != kMapTabIndex) return false;
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    return lifecycle == null || lifecycle == AppLifecycleState.resumed;
  }

  Offset? _tapDownPosition;

  /// Separates a deliberate one-finger tap from pinch / two-finger gestures.
  final MapTapTracker _tapTracker = MapTapTracker(slop: kMapTapSlop);

  /// Bottom safe-area inset the Mapbox ornaments were last laid out for.
  double? _appliedBottomInset;
  bool _ornamentsBusy = false;
  bool _ornamentsDirty = false;
  bool _annotationsBusy = false;
  bool _annotationsDirty = false;
  int _activePinGeneration = 0;
  bool _initialStyleSet = false;

  /// Language the pin labels were last built for.
  String? _labelLocale;

  bool _pendingLocationSettingsReturn = false;
  bool _requestingLocationPermission = false;

  bool _locationPuckEnabled = false;

  Campus get _selectedCampus => campuses[ref.read(campusProvider)];

  late final CameraViewportState _initialViewport;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    for (final entry in campusPois.entries) {
      for (final poi in entry.value) {
        _annotationToPoiMap['${entry.key}_${poi.place.name}'] = poi;
      }
    }
    _initialViewport = CameraViewportState(
      center: Point(coordinates: _selectedCampus.center),
      zoom: _selectedCampus.zoom,
      pitch: _pitch,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    // Rotation, a taller nav bar or a changed safe area move the bottom inset;
    // the ornaments are native views, so they must be told.
    if (_mapboxMap != null) {
      _fireAndForget(_applyOrnamentMargins(), 'ornament margins');
    }

    // Pin labels are map data, so a rebuild alone can't translate them. Follow
    // Localizations: l10nProvider can be stale in a localeProvider listener.
    final localeName = context.l10n.localeName;
    if (_labelLocale != localeName) {
      final isFirst = _labelLocale == null;
      _labelLocale = localeName;
      if (!isFirst) {
        _fireAndForget(_syncAnnotations(), 'sync annotations');
        _fireAndForget(_refreshActivePinLabel(), 'refresh active pin label');
      }
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final targetStyle = isDark ? kCustomStyleDark : kCustomStyleLight;

    if (!_initialStyleSet) {
      _currentStyleUri = targetStyle;
      _initialStyleSet = true;
      return;
    }

    if (_currentStyleUri != targetStyle) {
      _currentStyleUri = targetStyle;
      _styleLoaded = false;
      _mapLoadFailed = false;
      final map = _mapboxMap;
      if (map != null) {
        _fireAndForget(map.loadStyleURI(targetStyle), 'load style URI');
      }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);

    final isMapTabVisible = ref.read(activeTabProvider) == kMapTabIndex;

    // The puck is switched off in the background, so there is nothing to follow.
    // Ignore the brief `inactive` transition caused by the OS permission dialog.
    final isPermissionDialogInactive =
        state == AppLifecycleState.inactive && _requestingLocationPermission;
    if ((state == AppLifecycleState.paused ||
            state == AppLifecycleState.inactive) &&
        !isPermissionDialogInactive) {
      _resetLocateMode();
    }

    if (state == AppLifecycleState.resumed && _pendingLocationSettingsReturn) {
      _pendingLocationSettingsReturn = false;

      if (isMapTabVisible) {
        Future.microtask(() {
          if (mounted) {
            _fireAndForget(_centerOnUserLocation(), 'center on user');
          }
        });
        return;
      }
    }

    if (!_locationPuckEnabled) return;

    if ((state == AppLifecycleState.paused ||
            state == AppLifecycleState.inactive) &&
        !isPermissionDialogInactive) {
      final map = _mapboxMap;
      if (map != null) {
        _fireAndForget(
          map.location.updateSettings(
            LocationComponentSettings(enabled: false),
          ),
          'disable location puck',
        );
      }
    } else if (state == AppLifecycleState.resumed && isMapTabVisible) {
      _fireAndForget(_enableLocationPuck(), 'enable location puck');
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _filterDebounceTimer?.cancel();
    _popAnimationTimer?.cancel();
    _hidePinTimer?.cancel();
    _serviceStatusSub?.cancel();
    _isLocating.dispose();
    _locateMode.dispose();
    _styleLoadedNotifier.dispose();
    _mapLoadFailedNotifier.dispose();
    _searchHeaderHeight.dispose();
    _viewportController.dispose();
    super.dispose();
  }

  String _generateGeoJson() {
    final campusIndex = ref.read(campusProvider);
    final allPois = campusPois[campusIndex] ?? [];
    final l10n = context.l10n;
    final poiFilter = ref.read(poiFilterProvider);

    final List<Map<String, dynamic>> features = [];

    for (final poi in allPois) {
      if (!(poiFilter[poi.category] ?? true)) continue;

      final id = '${campusIndex}_${poi.place.name}';

      features.add({
        "type": "Feature",
        "geometry": {
          "type": "Point",
          "coordinates": [poi.position.lng, poi.position.lat],
        },
        "properties": {
          "id": id,
          "name": poi.localizedLabel(l10n),
          "category": poi.category.name,
          "icon": poi.mapboxIcon ?? poi.category.name,
        },
      });
    }

    return jsonEncode({"type": "FeatureCollection", "features": features});
  }

  Future<void> _disableLocationPuck() async {
    _locationPuckEnabled = false;
    final map = _mapboxMap;
    if (map == null) return;
    try {
      await map.location.updateSettings(
        LocationComponentSettings(enabled: false),
      );
    } catch (_) {}
  }

  Future<void> _enableLocationPuck() async {
    if (_mapboxMap == null || !_isMapVisibleAndForeground) return;

    try {
      final serviceEnabled = await geo.Geolocator.isLocationServiceEnabled();
      if (!mounted) return;
      if (!serviceEnabled) {
        await _disableLocationPuck();
        return;
      }

      final permission = await geo.Geolocator.checkPermission();
      if (!mounted) return;

      if (permission == geo.LocationPermission.whileInUse ||
          permission == geo.LocationPermission.always) {
        if (!_isMapVisibleAndForeground) return;
        final dpr = View.of(context).devicePixelRatio;
        final puck = await LocationPuckImages.build(
          devicePixelRatio: dpr,
          tilted: ref.read(mapViewModeProvider).isTilted,
        );
        if (!mounted || _mapboxMap == null || !_isMapVisibleAndForeground) {
          return;
        }

        await _mapboxMap!.location.updateSettings(
          LocationComponentSettings(
            enabled: true,
            // Rotates with the compass heading. Use PuckBearing.COURSE for
            // direction of travel.
            puckBearingEnabled: true,
            puckBearing: PuckBearing.HEADING,
            showAccuracyRing: true,
            accuracyRingColor: 0x261A73E8,
            accuracyRingBorderColor: 0x661A73E8,
            pulsingEnabled: false,
            locationPuck: LocationPuck(
              locationPuck2D: LocationPuck2D(
                // Only the bearing layer rotates, so the arrow lives there; top
                // stays transparent to hide the default dot. The shadow is
                // drawn only in the 3D view.
                topImage: puck.transparent,
                bearingImage: puck.arrow,
                shadowImage: puck.shadow,
                // Keep the arrow a readable size across zoom levels.
                scaleExpression: '["interpolate", ["linear"], ["zoom"], 12, 0.6, 18, 1.0, 22, 1.2]',
              ),
            ),
          ),
        );
        _locationPuckEnabled = true;
      } else {
        await _disableLocationPuck();
      }
    } catch (e) {
      debugPrint("Error enabling location puck: $e");
    }
  }

  /// Mapbox Standard hides symbols that sit behind 3D buildings. Keep pins and
  /// labels fully visible instead of letting buildings cut them off.
  Future<void> _keepSymbolsAboveBuildings(String layerId) async {
    try {
      await _mapboxMap!.setStyleLayerProperty(
        layerId,
        'icon-occlusion-opacity',
        1.0,
      );
      await _mapboxMap!.setStyleLayerProperty(
        layerId,
        'text-occlusion-opacity',
        1.0,
      );
    } catch (e) {
      debugPrint("Occlusion override unsupported for $layerId: $e");
    }
  }

  /// Creates the selected-pin source and layer once per style load, so a tap
  /// only has to update data and never builds anything.
  Future<void> _ensureActivePinLayer() async {
    final map = _mapboxMap;
    if (map == null || !mounted) return;

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = (isDark ? Colors.white : Colors.black).toARGB32();
    final textHaloColor = (isDark ? Colors.black : Colors.white).toARGB32();

    try {
      if (!await map.styleSourceExists(kSourceActivePin)) {
        await map.addSource(
          GeoJsonSource(id: kSourceActivePin, data: kEmptyFeatureCollection),
        );
      }

      if (await map.styleLayerExists(kLayerActivePin)) return;

      await map.addLayer(
        SymbolLayer(
          id: kLayerActivePin,
          sourceId: kSourceActivePin,
          iconImageExpression: ['get', 'icon'],
          iconSize: kBaseIconSize,
          iconAnchor: IconAnchor.BOTTOM,
          textFieldExpression: ['get', 'name'],
          textSize: 12.0,
          textAnchor: TextAnchor.TOP,
          textOffset: [0.0, 0.3],
          textColor: textColor,
          textHaloColor: textHaloColor,
          textHaloWidth: 2.0,
          iconAllowOverlap: true,
          textAllowOverlap: true,
          iconIgnorePlacement: true,
          textIgnorePlacement: true,
        ),
      );

      await _keepSymbolsAboveBuildings(kLayerActivePin);

      // Set once here; a tap then needs only plain property changes.
      await Future.wait([
        _setActivePinTransition(kPinFadeMs),
        _setIconSizeTransition(kPinPopMs),
      ]);
    } catch (e) {
      debugPrint("Error preparing active pin layer: $e");
    }
  }

  /// Call right before writing it, so the label is in the current language.
  String _activePinGeoJson(PoiMarker poi) => jsonEncode({
    "type": "FeatureCollection",
    "features": [
      {
        "type": "Feature",
        "geometry": {
          "type": "Point",
          "coordinates": [poi.position.lng, poi.position.lat],
        },
        "properties": {
          "name": poi.localizedLabel(context.l10n),
          "icon": poi.mapboxIcon ?? poi.category.name,
        },
      },
    ],
  });

  Future<void> _showActiveSearchPin(PoiMarker poi) async {
    final map = _mapboxMap;
    if (map == null) return;

    _activeSearchPoi = poi;
    _popAnimationTimer?.cancel();
    _hidePinTimer?.cancel();
    final pinGen = ++_activePinGeneration;

    if (!_styleLoaded) return;

    final reducedMotion = prefersReducedMotion(context);

    try {
      // Normally created at style load; this is only a safety net.
      if (!await map.styleSourceExists(kSourceActivePin)) {
        if (!mounted || pinGen != _activePinGeneration || !_styleLoaded) {
          return;
        }
        await _ensureActivePinLayer();
      }
      if (!mounted || pinGen != _activePinGeneration || !_styleLoaded) {
        return;
      }

      // One batch, so everything lands in the same frame. The pin then grows
      // natively; no Dart code runs during the grow.
      await Future.wait([
        map.setStyleSourceProperty(
          kSourceActivePin,
          'data',
          _activePinGeoJson(poi),
        ),
        map.setStyleLayerProperty(kLayerActivePin, 'icon-opacity', 1.0),
        map.setStyleLayerProperty(kLayerActivePin, 'text-opacity', 1.0),
        map.setStyleLayerProperty(
          kLayerActivePin,
          'icon-size',
          reducedMotion ? kActiveRestSize : kActivePeakSize,
        ),
      ]);

      if (reducedMotion ||
          !mounted ||
          pinGen != _activePinGeneration ||
          !_styleLoaded) {
        return;
      }

      // The only Dart-side step: settle from the peak to the resting size.
      _popAnimationTimer = Timer(const Duration(milliseconds: kPinPopMs), () {
        final map = _mapboxMap;
        if (!mounted ||
            pinGen != _activePinGeneration ||
            _activeSearchPoi == null ||
            map == null ||
            !_styleLoaded) {
          return;
        }
        _fireAndForget(
          map.setStyleLayerProperty(
            kLayerActivePin,
            'icon-size',
            kActiveRestSize,
          ),
          'settle active pin size',
        );
      });
    } catch (e) {
      debugPrint("Error showing active pin: $e");
    }
  }

  Future<void> _setActivePinTransition(int durationMs) async {
    final transition = {'duration': durationMs, 'delay': 0};

    await Future.wait([
      _mapboxMap!.setStyleLayerProperty(
        kLayerActivePin,
        'icon-opacity-transition',
        transition,
      ),
      _mapboxMap!.setStyleLayerProperty(
        kLayerActivePin,
        'text-opacity-transition',
        transition,
      ),
    ]);
  }

  Future<void> _setIconSizeTransition(int durationMs) async {
    if (_mapboxMap == null) return;

    try {
      await _mapboxMap!.setStyleLayerProperty(
        kLayerActivePin,
        'icon-size-transition',
        {'duration': durationMs, 'delay': 0},
      );
    } catch (e) {
      debugPrint(
        "icon-size-transition unsupported, size will snap instead of animate: $e",
      );
    }
  }

  Future<void> _hideActiveSearchPin() async {
    if (_activeSearchPoi == null) return;

    _popAnimationTimer?.cancel();
    _hidePinTimer?.cancel();
    final pinGen = ++_activePinGeneration;

    final targetPoi = _activeSearchPoi!;
    _activeSearchPoi = null;

    if (_mapboxMap == null || !_styleLoaded) return;

    final isCategoryVisible =
        ref.read(poiFilterProvider)[targetPoi.category] ?? true;

    bool isCurrent() =>
        mounted &&
        pinGen == _activePinGeneration &&
        _mapboxMap != null &&
        _styleLoaded;

    try {
      if (isCategoryVisible) {
        await Future.wait([
          _setActivePinTransition(0),
          _setIconSizeTransition(0),
        ]);
        if (!isCurrent()) return;

        await Future.wait([
          _mapboxMap!.setStyleLayerProperty(
            kLayerActivePin,
            'icon-opacity',
            0.0,
          ),
          _mapboxMap!.setStyleLayerProperty(
            kLayerActivePin,
            'text-opacity',
            0.0,
          ),
        ]);
        if (!isCurrent()) return;

        await _mapboxMap!.setStyleSourceProperty(
          kSourceActivePin,
          'data',
          kEmptyFeatureCollection,
        );
        if (!isCurrent()) return;

        // Back to the base size while invisible, so the next pop grows from
        // the size of an ordinary pin.
        await _mapboxMap!.setStyleLayerProperty(
          kLayerActivePin,
          'icon-size',
          kBaseIconSize,
        );
        if (!isCurrent()) return;

        await Future.wait([
          _setActivePinTransition(kPinFadeMs),
          _setIconSizeTransition(kPinPopMs),
        ]);
      } else {
        await Future.wait([
          _mapboxMap!.setStyleLayerProperty(
            kLayerActivePin,
            'icon-opacity',
            0.0,
          ),
          _mapboxMap!.setStyleLayerProperty(
            kLayerActivePin,
            'text-opacity',
            0.0,
          ),
        ]);
        if (!isCurrent()) return;

        _hidePinTimer?.cancel();
        _hidePinTimer = Timer(const Duration(milliseconds: 300), () {
          final map = _mapboxMap;
          if (!mounted ||
              pinGen != _activePinGeneration ||
              _activeSearchPoi != null ||
              map == null ||
              !_styleLoaded) {
            return;
          }
          _fireAndForget(
            Future.wait([
              map.setStyleSourceProperty(
                kSourceActivePin,
                'data',
                kEmptyFeatureCollection,
              ),
              map.setStyleLayerProperty(
                kLayerActivePin,
                'icon-size',
                kBaseIconSize,
              ),
            ]),
            'clear active pin',
          );
        });
      }
    } catch (e) {
      debugPrint("Error hiding active pin: $e");
    }
  }

  bool _suppressCampusCenterFlyTo = false;

  void _onCampusChanged(int newIndex) {
    final newCampus = campuses[newIndex];

    if (_suppressCampusCenterFlyTo) {
      _suppressCampusCenterFlyTo = false;
    } else {
      _resetLocateMode();
      final map = _mapboxMap;
      if (map != null) {
        _fireAndForget(
          map.flyTo(
            CameraOptions(
              center: Point(coordinates: newCampus.center),
              zoom: newCampus.zoom,
              bearing: 0.0,
              pitch: _pitch,
            ),
            MapAnimationOptions(duration: _motionMs(650)),
          ),
          'fly to campus',
        );
      }
    }

    _fireAndForget(_syncAnnotations(), 'sync annotations');
  }

  void _onFilterChanged() {
    _filterDebounceTimer?.cancel();

    _filterDebounceTimer = Timer(const Duration(milliseconds: 200), () {
      if (mounted) _fireAndForget(_syncAnnotations(), 'sync annotations');
    });
  }

  Future<void> _refreshActivePinLabel() async {
    final map = _mapboxMap;
    final poi = _activeSearchPoi;
    if (map == null || poi == null || !_styleLoaded) return;
    final pinGen = _activePinGeneration;

    try {
      if (!await map.styleSourceExists(kSourceActivePin)) return;
      // The pin may have been hidden or replaced meanwhile.
      if (!mounted || pinGen != _activePinGeneration || !_styleLoaded) return;

      await map.setStyleSourceProperty(
        kSourceActivePin,
        'data',
        _activePinGeoJson(poi),
      );
    } catch (e) {
      debugPrint("Error refreshing active pin label: $e");
    }
  }

  Future<void> _onMapCreated(MapboxMap mapboxMap) async {
    _mapboxMap = mapboxMap;

    // Defense in depth: guarantee the initial camera lands on the selected
    // campus even if a parent rebuild interrupts MapWidget before creation.
    await mapboxMap.setCamera(
      CameraOptions(
        center: Point(coordinates: _selectedCampus.center),
        zoom: _selectedCampus.zoom,
        bearing: 0.0,
        pitch: _pitch,
      ),
    );

    await mapboxMap.scaleBar.updateSettings(ScaleBarSettings(enabled: false));

    _appliedBottomInset = null;
    await _applyOrnamentMargins();

    await _applyViewModeToStyle(ref.read(mapViewModeProvider));
    await _enableLocationPuck();
  }

  /// Lays out the Mapbox compass, logo and attribution above the safe area
  /// and the floating nav bar. Re-run whenever the bottom inset changes.
  ///
  /// Calls that arrive while a layout is in flight are folded into one more
  /// pass, so overlapping inset changes can't interleave native updates and
  /// leave stale margins behind.
  Future<void> _applyOrnamentMargins() async {
    if (_ornamentsBusy) {
      _ornamentsDirty = true;
      return;
    }
    _ornamentsBusy = true;
    try {
      do {
        _ornamentsDirty = false;
        await _layoutOrnaments();
      } while (_ornamentsDirty && mounted);
    } finally {
      _ornamentsBusy = false;
    }
  }

  Future<void> _layoutOrnaments() async {
    final map = _mapboxMap;
    if (map == null || !mounted) return;

    final inset = MediaQuery.paddingOf(context).bottom;
    if (_appliedBottomInset == inset) return;
    _appliedBottomInset = inset;

    final double base = inset + 10.0;
    // The compass sits just above the locate button.
    final double compassBottom =
        inset +
        kLocateButtonBottomOffset +
        CenterOnMeButton.size +
        kCompassGapAboveLocateButton;

    try {
      await map.compass.updateSettings(
        CompassSettings(
          enabled: true,
          position: OrnamentPosition.BOTTOM_RIGHT,
          marginBottom: compassBottom,
          marginRight: 19.0,
        ),
      );
      await map.logo.updateSettings(
        LogoSettings(
          position: OrnamentPosition.BOTTOM_LEFT,
          marginBottom: base,
          marginLeft: 15.0,
        ),
      );
      await map.attribution.updateSettings(
        AttributionSettings(
          position: OrnamentPosition.BOTTOM_LEFT,
          marginBottom: base,
          marginLeft: 100.0,
        ),
      );
    } catch (e) {
      // Let the next inset change try again.
      _appliedBottomInset = null;
      debugPrint('Error laying out map ornaments: $e');
    }
  }

  /// Runs [future] without awaiting it, but logs a failure instead of letting
  /// it escape as an unhandled async error.
  void _fireAndForget(Future<void> future, String what) {
    unawaited(
      future.catchError((Object e, StackTrace st) {
        debugPrint('Error in $what: $e');
      }),
    );
  }

  Future<void> _handleMapTap(Offset localPosition) async {
    if (_mapboxMap == null || _tapInFlight || _isPoiSheetOpen) return;
    _tapInFlight = true;

    try {
      final tappedPoi = await _poiNearTap(localPosition);
      if (tappedPoi == null || !mounted || _isPoiSheetOpen) return;

      unawaited(HapticFeedback.selectionClick());

      _fireAndForget(_showActiveSearchPin(tappedPoi), 'show search pin');
      _fireAndForget(
        _showPoiDetailSheet(
          tappedPoi,
          // No zoom: the pin is already on screen, so the camera only shifts it
          // clear of the sheet and keeps the user's own zoom.
          flyDurationMs: kPoiFlyMs,
          nearby: true,
        ),
        'show POI sheet',
      );
    } catch (e) {
      debugPrint("Error handling map tap: $e");
    } finally {
      _tapInFlight = false;
    }
  }

  /// The pin closest to a tap, searching a [kPinTapRadius] box around it
  /// rather than the single touched pixel, so a thumb doesn't have to land on
  /// the ~26 dp wide pin exactly.
  Future<PoiMarker?> _poiNearTap(Offset tap) async {
    final map = _mapboxMap;
    if (map == null) return null;

    final features = await map.queryRenderedFeatures(
      RenderedQueryGeometry.fromScreenBox(
        ScreenBox(
          min: ScreenCoordinate(
            x: tap.dx - kPinTapRadius,
            y: tap.dy - kPinTapRadius,
          ),
          max: ScreenCoordinate(
            x: tap.dx + kPinTapRadius,
            y: tap.dy + kPinTapRadius,
          ),
        ),
      ),
      RenderedQueryOptions(layerIds: [kLayerCampusPoi]),
    );

    final candidates = <PoiMarker>[];
    final points = <Point>[];

    for (final item in features) {
      final Map<String?, Object?>? raw = item?.queriedFeature.feature;
      if (raw == null) continue;

      final properties = raw['properties'];
      final geometry = raw['geometry'];
      if (properties is! Map || geometry is! Map) continue;

      final poi = _annotationToPoiMap[properties['id']?.toString()];
      final coordinates = geometry['coordinates'];
      if (poi == null || coordinates is! List || coordinates.length < 2) {
        continue;
      }
      final lng = coordinates[0];
      final lat = coordinates[1];
      if (lng is! num || lat is! num) continue;
      if (candidates.contains(poi)) continue;

      candidates.add(poi);
      points.add(Point(coordinates: Position(lng.toDouble(), lat.toDouble())));
    }

    if (candidates.isEmpty) return null;
    if (candidates.length == 1) return candidates.first;

    // Several pins in reach: take the one whose body is nearest the tap. A
    // pin's coordinate is its tip, so its visual centre sits above it.
    try {
      final pixels = await map.pixelsForCoordinates(points);
      const double bodyCentreOffset = kBaseIconSize * 64 / 2;

      var best = 0;
      var bestDistance = double.infinity;
      for (var i = 0; i < pixels.length; i++) {
        final dx = pixels[i].x - tap.dx;
        final dy = pixels[i].y - bodyCentreOffset - tap.dy;
        final distance = dx * dx + dy * dy;
        if (distance < bestDistance) {
          bestDistance = distance;
          best = i;
        }
      }
      return candidates[best];
    } catch (_) {
      return candidates.first;
    }
  }

  Future<void> _applyMapBounds(MapboxMap mapboxMap) async {
    await mapboxMap.setBounds(
      CameraBoundsOptions(
        bounds: CoordinateBounds(
          southwest: Point(
            coordinates: Position(kCampusBounds.swLng, kCampusBounds.swLat),
          ),
          northeast: Point(
            coordinates: Position(kCampusBounds.neLng, kCampusBounds.neLat),
          ),
          infiniteBounds: false,
        ),
        minZoom: 13,
        maxZoom: 18.0,
      ),
    );
  }

  Future<void> _syncAnnotations({bool force = false}) async {
    if (_mapboxMap == null || (!force && !_styleLoaded)) return;
    if (_annotationsBusy) {
      _annotationsDirty = true;
      return;
    }
    _annotationsBusy = true;
    try {
      do {
        _annotationsDirty = false;
        await _syncAnnotationsOnce();
      } while (_annotationsDirty && mounted && _mapboxMap != null);
    } finally {
      _annotationsBusy = false;
    }
  }

  Future<void> _syncAnnotationsOnce() async {
    final map = _mapboxMap;
    if (map == null || !mounted) return;

    final geoJsonString = _generateGeoJson();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final textColor = (isDark ? Colors.white : Colors.black).toARGB32();
    final textHaloColor = (isDark ? Colors.black : Colors.white).toARGB32();

    try {
      final sourceExists = await map.styleSourceExists(kSourceCampusPois);
      if (!mounted || _mapboxMap != map) return;

      if (sourceExists) {
        await map.setStyleSourceProperty(
          kSourceCampusPois,
          'data',
          geoJsonString,
        );
      } else {
        await map.addSource(
          GeoJsonSource(id: kSourceCampusPois, data: geoJsonString),
        );
      }
      if (!mounted || _mapboxMap != map) return;

      final poiLayerExists = await map.styleLayerExists(kLayerCampusPoi);
      if (!mounted || _mapboxMap != map) return;

      if (!poiLayerExists) {
        await map.addLayer(
          SymbolLayer(
            id: kLayerCampusPoi,
            sourceId: kSourceCampusPois,
            iconImageExpression: ['get', 'icon'],
            iconSize: kBaseIconSize,
            iconAnchor: IconAnchor.BOTTOM,
            iconAllowOverlap: false,
            iconIgnorePlacement: false,
            textFieldExpression: ['get', 'name'],
            textSize: 12.0,
            textAnchor: TextAnchor.TOP,
            textOffset: [0.0, 0.3],
            textColor: textColor,
            textHaloColor: textHaloColor,
            textHaloWidth: 1.5,
            textAllowOverlap: false,
            textOptional: true,
            textOpacityExpression: [
              'interpolate',
              ['linear'],
              ['zoom'],
              15.0,
              0.0,
              15.4,
              1.0,
            ],
          ),
        );
        await _keepSymbolsAboveBuildings(kLayerCampusPoi);
      } else {
        await map.setStyleLayerProperty(
          kLayerCampusPoi,
          'text-color',
          textColor,
        );

        await map.setStyleLayerProperty(
          kLayerCampusPoi,
          'text-halo-color',
          textHaloColor,
        );
      }
    } catch (e) {
      debugPrint("Error syncing annotations: $e");
    }
  }

  /// Last time the "map could not load" notice was shown. Mapbox reports one
  /// event per failed tile, so without a cooldown a dead connection would
  /// re-show the notice every few seconds.
  DateTime? _lastLoadErrorNoticeAt;
  static const Duration _loadErrorNoticeCooldown = Duration(seconds: 60);

  /// The base map could not fetch its style, a source or a tile, which in
  /// practice means no usable connection. Without this the user sees a blank
  /// map and no explanation. Search and pins keep working (they are local),
  /// so the message says only that the map itself is the problem.
  void _onMapLoadError(MapLoadingErrorEventData event) {
    if (!mounted) return;
    // Sprite and glyph misses only affect icons and labels, not the base map.
    if (event.type != MapLoadErrorType.STYLE &&
        event.type != MapLoadErrorType.SOURCE &&
        event.type != MapLoadErrorType.TILE) {
      return;
    }
    debugPrint('Map load error (${event.type.name}): ${event.message}');

    // Persist the failure even while another tab is active so returning to the
    // map shows recovery instead of a blank canvas.
    if (!_mapLoadFailed) {
      _mapLoadFailed = true;
    }

    // Do not announce over another active tab.
    if (ref.read(activeTabProvider) != kMapTabIndex) return;

    final now = DateTime.now();
    final last = _lastLoadErrorNoticeAt;
    if (last != null && now.difference(last) < _loadErrorNoticeCooldown) {
      return;
    }
    _lastLoadErrorNoticeAt = now;

    final l10n = ref.read(l10nProvider);
    _announce(l10n.map_err_load_failed);
  }

  /// Reloads the current style, which makes Mapbox request its tiles again.
  /// [_onStyleLoaded] re-applies bounds, 3D mode and pins afterwards.
  Future<void> _retryMapLoad() async {
    final mapboxMap = _mapboxMap;
    if (mapboxMap == null) return;

    // Allow the notice again if this attempt fails too.
    _lastLoadErrorNoticeAt = null;
    _mapLoadFailed = false;
    _styleLoaded = false;
    try {
      await mapboxMap.loadStyleURI(_currentStyleUri ?? kCustomStyleLight);
    } catch (e) {
      debugPrint('Map retry failed: $e');
      if (mounted) _mapLoadFailed = true;
    }
  }

  Future<void> _onStyleLoaded(StyleLoadedEventData event) async {
    if (!mounted || _mapboxMap == null) return;

    await _applyMapBounds(_mapboxMap!);
    // A style load resets import settings, so re-apply 3D on/off every time.
    await _applyViewModeToStyle(ref.read(mapViewModeProvider));
    await _syncAnnotations(force: true);
    // After the POI layer, so the selected pin draws on top of it.
    await _ensureActivePinLayer();
    if (!mounted) return;
    _styleLoaded = true;
    _mapLoadFailed = false;
    // Syncs requested while the style was still loading were skipped.
    _fireAndForget(_syncAnnotations(), 'sync annotations');

    final pending = ref.read(mapFocusProvider);
    if (pending != null) {
      _handleMapFocusRequest(pending);
    } else if (_activeSearchPoi != null) {
      await _showActiveSearchPin(_activeSearchPoi!);
    }
  }

  Future<void> _showPoiDetailSheet(
    PoiMarker poi, {
    double? zoom,
    int flyDurationMs = 350,
    bool nearby = false,
  }) async {
    if (_isPoiSheetOpen) return;
    _isPoiSheetOpen = true;
    try {
      FocusManager.instance.primaryFocus?.unfocus();

      final reducedMotion = prefersReducedMotion(context);

      // Decode the photo while the camera is already moving.
      unawaited(precachePoiImage(context, poi));

      // Start the camera now, using the last measured sheet height as a guess,
      // instead of waiting for the sheet to be built and laid out. Camera, pin
      // and sheet then start together and finish within a beat of each other.
      final double estimate =
          _lastSheetHeight ??
          MediaQuery.sizeOf(context).height * kSheetHeightGuess;
      var appliedHeight = estimate;

      // True until the sheet starts leaving. Camera moves that were started for
      // this sheet but finish later (the zoom lookup, a height correction) must
      // not land after the camera has been put back or overwrite a newer frame.
      var sheetOpen = true;
      var framingGen = 0;
      var hasMeasuredHeight = false;

      final initialGen = ++framingGen;
      _fireAndForget(
        _centerPoiAboveSheet(
          poi,
          estimate,
          zoom: zoom,
          durationMs: flyDurationMs,
          ease: nearby,
          isCurrent: () => sheetOpen && framingGen == initialGen,
        ),
        'center POI above sheet',
      );

      var cameraRestored = false;
      void restoreCamera(int durationMs) {
        sheetOpen = false;
        if (cameraRestored || !mounted) return;
        cameraRestored = true;

        _fireAndForget(_hideActiveSearchPin(), 'hide active pin');
        _resetLocateMode();

        final map = _mapboxMap;
        if (map != null) {
          _fireAndForget(
            map.easeTo(
              CameraOptions(
                center: Point(
                  coordinates: Position(poi.position.lng, poi.position.lat),
                ),
                padding: MbxEdgeInsets(
                  top: 0.0,
                  left: 0.0,
                  bottom: 0.0,
                  right: 0.0,
                ),
              ),
              MapAnimationOptions(duration: _motionMs(durationMs)),
            ),
            'restore camera',
          );
        }
      }

      await showGlassModalBottomSheet<void>(
        context: context,
        barrierColor: Colors.black.withValues(alpha: kPoiSheetScrimAlpha),
        sheetAnimationStyle: reducedMotion
            ? AnimationStyle.noAnimation
            : const AnimationStyle(
                duration: Duration(milliseconds: kSheetOpenMs),
                reverseDuration: Duration(milliseconds: kSheetCloseMs),
                curve: Curves.easeOutCubic,
                reverseCurve: Curves.easeInCubic,
              ),
        // Put the map back while the sheet is still sliding away, not after it
        // has gone, so the pin and the sheet leave together.
        onDismissStart: () => restoreCamera(kSheetCloseMs),
        onHeightChanged: (height) {
          _lastSheetHeight = height;

          // A report during the exit animation must not pull the camera back up.
          if (!sheetOpen) return;

          // Only correct the camera if the guess was visibly off.
          if ((height - appliedHeight).abs() < kSheetHeightTolerance) return;
          appliedHeight = height;

          final myGen = ++framingGen;
          final isFirstCorrection = !hasMeasuredHeight;
          hasMeasuredHeight = true;

          _fireAndForget(
            _centerPoiAboveSheet(
              poi,
              height,
              zoom: zoom,
              durationMs: isFirstCorrection ? flyDurationMs : 300,
              ease: isFirstCorrection ? nearby : true,
              isCurrent: () => sheetOpen && framingGen == myGen,
            ),
            're-center POI above sheet',
          );
        },
        builder: (context) => PoiDetailSheet(
          poi: poi,
          onOpenInMaps: () {
            Navigator.pop(context);
            _openInMapsApp(poi);
          },
        ),
      );

      if (mounted) {
        FocusManager.instance.primaryFocus?.unfocus();
        // Normally already done when the sheet started leaving; this is the
        // safety net for a sheet that closed without animating.
        restoreCamera(350);
      }
    } finally {
      _isPoiSheetOpen = false;
    }
  }

  /// Keeps the zoom the user already has when it is closer than [minZoom], so
  /// opening a place never zooms them back out.
  Future<double> _zoomForPoi(double minZoom) async {
    try {
      final camera = await _mapboxMap?.getCameraState();
      if (camera == null) return minZoom;
      return camera.zoom.clamp(minZoom, kFollowMaxZoom).toDouble();
    } catch (_) {
      return minZoom;
    }
  }

  /// Moves the camera so [poi] sits in the visible band above the sheet.
  /// [ease] gives a steady ease for a pin that is already on screen; the
  /// default fly adds a zoom-out arc that suits far jumps (search, campus
  /// changes) but looks floaty for a short hop.
  Future<void> _centerPoiAboveSheet(
    PoiMarker poi,
    double sheetHeight, {
    double? zoom,
    int durationMs = 350,
    bool ease = false,
    bool Function()? isCurrent,
  }) async {
    if (!mounted || _mapboxMap == null) return;
    if (isCurrent != null && !isCurrent()) return;

    _resetLocateMode();

    const double breathingRoom = 16.0;
    const double minVisibleBand = 96.0;

    final double topPadding =
        kSearchBarTopOffset + _searchHeaderHeight.value + breathingRoom;

    final double mapHeight =
        MediaQuery.sizeOf(context).height - MediaQuery.paddingOf(context).top;

    final double maxBottomPadding = (mapHeight - topPadding - minVisibleBand)
        .clamp(0.0, mapHeight);

    final double bottomPadding = (sheetHeight + breathingRoom).clamp(
      0.0,
      maxBottomPadding,
    );

    final int ms = _motionMs(durationMs);
    final double? targetZoom = zoom == null ? null : await _zoomForPoi(zoom);
    if (!mounted || _mapboxMap == null) return;
    // The sheet may have been dismissed while the camera state was being read.
    // Moving the camera now would zoom in above a sheet that is already gone.
    if (isCurrent != null && !isCurrent()) return;

    final camera = CameraOptions(
      center: Point(coordinates: Position(poi.position.lng, poi.position.lat)),
      zoom: targetZoom,
      padding: MbxEdgeInsets(
        top: topPadding,
        left: 0.0,
        bottom: bottomPadding,
        right: 0.0,
      ),
    );
    final animation = MapAnimationOptions(duration: ms);

    if (ease) {
      await _mapboxMap!.easeTo(camera, animation);
    } else {
      await _mapboxMap!.flyTo(camera, animation);
    }
  }

  void _onCampusSelected(int index) {
    if (ref.read(campusProvider) == index) return;

    ref.read(campusProvider.notifier).setCampus(index);
  }

  void _handleMapFocusRequest(MapFocusRequest request) {
    if (_mapboxMap == null || !_styleLoaded) return;
    ref.read(mapFocusProvider.notifier).consume();
    _onPoiSearched(request.poi, request.campusIndex);
  }

  void _onPoiSearched(PoiMarker poi, int campusIndex) {
    if (_isPoiSheetOpen) return;

    _fireAndForget(_showActiveSearchPin(poi), 'show search pin');

    if (ref.read(campusProvider) != campusIndex) {
      // The POI fly-to below already handles the camera transition.
      _suppressCampusCenterFlyTo = true;
      ref.read(campusProvider.notifier).setCampus(campusIndex);
    }

    _fireAndForget(
      _showPoiDetailSheet(poi, zoom: 17.5, flyDurationMs: 800),
      'show POI sheet',
    );
  }

  /// Animation length that respects the system "reduce motion" setting.
  int _motionMs(int ms) => prefersReducedMotion(context) ? 0 : ms;

  /// Keeps the user's zoom when it is already close, never zooms out past the
  /// campus view and never beyond the map's maximum.
  Future<double> _zoomForLocate() async {
    final campusZoom = _selectedCampus.zoom.toDouble();
    final lower = campusZoom < kFollowMaxZoom ? campusZoom : kFollowMaxZoom;
    try {
      final camera = await _mapboxMap?.getCameraState();
      if (camera == null) return lower;
      return camera.zoom.clamp(lower, kFollowMaxZoom).toDouble();
    } catch (_) {
      return lower;
    }
  }

  FollowPuckViewportState _followState(double zoom) => FollowPuckViewportState(
    zoom: zoom,
    pitch: _pitch,
    bearing: _followRotates
        ? const FollowPuckViewportStateBearingHeading()
        : const FollowPuckViewportStateBearingConstant(0),
  );

  ViewportTransition get _followTransition => _followRotates
      ? const DefaultViewportTransition()
      : const ImmediateViewportTransition();

  /// Switches the map between the flat 2D view and the tilted 3D view.
  Future<void> _applyViewMode(MapViewMode mode) async {
    final map = _mapboxMap;
    if (map == null) return;

    // Read the context before any await.
    final tiltMs = _motionMs(600);

    await _applyViewModeToStyle(mode);
    if (!mounted) return;

    try {
      if (_locateMode.value == LocateMode.following) {
        // The follow camera owns the pitch, so give it the new one.
        final zoom = await _zoomForLocate();
        if (!mounted || _locateMode.value != LocateMode.following) return;
        _viewportController.moveTo(
          _followState(zoom),
          transition: _followTransition,
          completion: (_) {},
        );
      } else {
        await map.flyTo(
          CameraOptions(pitch: mode.pitch),
          MapAnimationOptions(duration: tiltMs),
        );
      }
    } catch (e) {
      debugPrint('Changing map view failed: $e');
    }

    // Swap the location arrow for the flat or the tilt-aware one.
    if (mounted && _locationPuckEnabled) await _enableLocationPuck();
  }

  /// The parts of the 2D/3D choice that live in the map itself: whether the
  /// user may tilt, and whether 3D buildings are drawn.
  Future<void> _applyViewModeToStyle(MapViewMode mode) async {
    final map = _mapboxMap;
    if (map == null) return;

    try {
      // In 2D there is nothing to tilt toward, and a stray two-finger drag
      // should not break the flat view.
      await map.gestures.updateSettings(
        GesturesSettings(pitchEnabled: mode.isTilted),
      );
    } catch (e) {
      debugPrint('Updating tilt gesture failed: $e');
    }

    try {
      // Mapbox Standard setting. Styles without it ignore the call.
      await map.setStyleImportConfigProperty(
        'basemap',
        'show3dObjects',
        mode.isTilted,
      );
    } catch (e) {
      debugPrint('Toggling 3D objects failed: $e');
    }
  }

  Future<void> _onLocatePressed() async {
    if (_modeBusy || _isLocating.value || _mapboxMap == null) return;

    switch (nextLocateMode(_locateMode.value)) {
      case LocateMode.centered:
        if (_locateMode.value == LocateMode.following) {
          await _stopFollowing();
        } else {
          await _centerOnUserLocation();
        }
      case LocateMode.following:
        await _startFollowing();
      case LocateMode.idle:
        _resetLocateMode();
    }
  }

  /// Ends centred/following because the camera moved away from the user.
  /// Safe to call at any time, including when already idle.
  void _resetLocateMode() {
    ++_locateGeneration;
    _isLocating.value = false;
    final wasFollowing = _locateMode.value == LocateMode.following;

    _serviceStatusSub?.cancel();
    _serviceStatusSub = null;

    if (_locateMode.value != LocateMode.idle) {
      _locateMode.value = afterCameraMovedAway(_locateMode.value);
    }

    if (wasFollowing && mounted) {
      // Hand the camera back; jump, don't animate.
      _viewportController.moveTo(
        const IdleViewportState(),
        transition: null,
        completion: (_) {},
      );
    }
  }

  /// Any one-finger drag or two-finger gesture is the user taking the camera.
  void _handleMapPointerMove(PointerMoveEvent event) {
    if (_locateMode.value == LocateMode.idle &&
        !_isLocating.value &&
        !_modeBusy) {
      return;
    }

    final down = _tapDownPosition;
    if (down == null) return;

    if ((event.localPosition - down).distance > kUserGestureSlop) {
      _resetLocateMode();
    }
  }

  Future<void> _startFollowing() async {
    final map = _mapboxMap;
    if (map == null || !_isMapVisibleAndForeground) return;

    final gen = ++_locateGeneration;
    _modeBusy = true;
    // Read everything that needs the BuildContext before the first await.
    final l10n = ref.read(l10nProvider);
    final reducedMotion = prefersReducedMotion(context);

    try {
      // Location may have been switched off since the last tap.
      final serviceEnabled = await geo.Geolocator.isLocationServiceEnabled();
      final permission = await geo.Geolocator.checkPermission();
      final granted =
          permission == geo.LocationPermission.whileInUse ||
          permission == geo.LocationPermission.always;

      if (!mounted || gen != _locateGeneration || !_isMapVisibleAndForeground) {
        return;
      }

      if (!serviceEnabled || !granted) {
        _resetLocateMode();
        _showMessage(l10n.map_err_follow_failed);
        return;
      }

      if (!_locationPuckEnabled) await _enableLocationPuck();
      if (!mounted || gen != _locateGeneration || !_isMapVisibleAndForeground) {
        return;
      }

      if (!_locationPuckEnabled) {
        _resetLocateMode();
        _showMessage(l10n.map_err_follow_failed);
        return;
      }

      final zoom = await _zoomForLocate();
      if (!mounted || gen != _locateGeneration || !_isMapVisibleAndForeground) {
        return;
      }

      // Heading-up turns the map continuously, which is a problem for people
      // who asked the system for reduced motion. They get north-up following.
      _followRotates = !reducedMotion;
      _viewportController.moveTo(
        _followState(zoom),
        transition: _followTransition,
        completion: (_) {},
      );

      _locateMode.value = LocateMode.following;
      _watchLocationService();
      _announce(
        reducedMotion
            ? l10n.map_announce_following_location
            : l10n.map_announce_following_heading,
      );
    } catch (e, st) {
      debugPrint('Start following failed: $e\n$st');
      if (mounted && gen == _locateGeneration && _isMapVisibleAndForeground) {
        _resetLocateMode();
        _showMessage(l10n.map_err_follow_failed);
      }
    } finally {
      _modeBusy = false;
    }
  }

  /// Back to a north-up camera on the user.
  Future<void> _stopFollowing() async {
    final map = _mapboxMap;
    if (map == null || !_isMapVisibleAndForeground) return;

    final gen = ++_locateGeneration;
    _modeBusy = true;
    final l10n = ref.read(l10nProvider);

    try {
      unawaited(_serviceStatusSub?.cancel());
      _serviceStatusSub = null;

      _viewportController.moveTo(
        const IdleViewportState(),
        transition: null,
        completion: (_) {},
      );

      await map.flyTo(
        CameraOptions(bearing: 0.0, pitch: _pitch),
        MapAnimationOptions(duration: _motionMs(500)),
      );

      if (!mounted || gen != _locateGeneration || !_isMapVisibleAndForeground) {
        return;
      }
      _locateMode.value = LocateMode.centered;
      _announce(l10n.map_announce_follow_stopped);
    } catch (e, st) {
      debugPrint('Stop following failed: $e\n$st');
      if (mounted && gen == _locateGeneration) _resetLocateMode();
    } finally {
      _modeBusy = false;
    }
  }

  /// Leaves follow mode if the user turns location services off meanwhile.
  void _watchLocationService() {
    _serviceStatusSub?.cancel();
    try {
      _serviceStatusSub = geo.Geolocator.getServiceStatusStream().listen((
        status,
      ) {
        if (!mounted || status != geo.ServiceStatus.disabled) return;
        if (_locateMode.value != LocateMode.following) return;

        final l10n = ref.read(l10nProvider);
        _resetLocateMode();
        _showMessage(l10n.map_err_follow_service_off);
        _announce(l10n.map_err_follow_service_off);
      }, onError: (Object e) => debugPrint('Service status stream: $e'));
    } catch (e) {
      // Not available on every platform; following still works without it.
      debugPrint('Service status stream unavailable: $e');
    }
  }

  Future<void> _centerOnUserLocation() async {
    if (_isLocating.value || !_isMapVisibleAndForeground) return;
    final gen = ++_locateGeneration;
    _isLocating.value = true;
    final l10n = ref.read(l10nProvider);

    try {
      final serviceEnabled = await geo.Geolocator.isLocationServiceEnabled();
      if (!mounted || gen != _locateGeneration || !_isMapVisibleAndForeground) {
        return;
      }

      if (!serviceEnabled) {
        _showMessage(
          l10n.map_err_enable_location,
          actionLabel: l10n.map_action_open_settings,
          onAction: () {
            _pendingLocationSettingsReturn = true;
            _fireAndForget(
              geo.Geolocator.openLocationSettings(),
              'open location settings',
            );
          },
        );
        return;
      }

      geo.LocationPermission permission =
          await geo.Geolocator.checkPermission();
      if (!mounted || gen != _locateGeneration || !_isMapVisibleAndForeground) {
        return;
      }

      if (permission == geo.LocationPermission.denied) {
        _requestingLocationPermission = true;
        try {
          permission = await geo.Geolocator.requestPermission();
        } finally {
          _requestingLocationPermission = false;
        }
        if (!mounted ||
            gen != _locateGeneration ||
            !_isMapVisibleAndForeground) {
          return;
        }
      }

      if (permission == geo.LocationPermission.deniedForever) {
        _showMessage(
          l10n.map_err_permission_denied_forever,
          actionLabel: l10n.map_action_open_settings,
          onAction: () {
            _pendingLocationSettingsReturn = true;
            _fireAndForget(openAppSystemSettings(), 'open app settings');
          },
        );
        return;
      }

      if (permission == geo.LocationPermission.denied) {
        _showMessage(l10n.map_err_permission_denied);
        return;
      }

      await _enableLocationPuck();
      if (!mounted || gen != _locateGeneration || !_isMapVisibleAndForeground) {
        return;
      }

      final position = await geo.Geolocator.getCurrentPosition(
        locationSettings: const geo.LocationSettings(
          accuracy: geo.LocationAccuracy.high,
          distanceFilter: 10,
          // Fail fast when a GPS fix is unavailable.
          timeLimit: Duration(seconds: 10),
        ),
      );

      if (!mounted || gen != _locateGeneration || !_isMapVisibleAndForeground) {
        return;
      }

      final bool isOutsideBounds =
          position.longitude < kCampusBounds.swLng ||
          position.longitude > kCampusBounds.neLng ||
          position.latitude < kCampusBounds.swLat ||
          position.latitude > kCampusBounds.neLat;

      if (isOutsideBounds) {
        _showMessage(l10n.map_err_outside_bounds);
        // The SnackBar's live region alone doesn't reliably announce here.
        _announce(l10n.map_err_outside_bounds);

        _resetLocateMode();
        final map = _mapboxMap;
        if (map != null) {
          _fireAndForget(
            map.flyTo(
              CameraOptions(
                center: Point(coordinates: _selectedCampus.center),
                zoom: _selectedCampus.zoom,
                bearing: 0.0,
                pitch: _pitch,
              ),
              MapAnimationOptions(duration: _motionMs(1000)),
            ),
            'fly back to campus',
          );
        }
      } else {
        final zoom = await _zoomForLocate();
        if (!mounted ||
            gen != _locateGeneration ||
            !_isMapVisibleAndForeground) {
          return;
        }

        final map = _mapboxMap;
        if (map != null) {
          _fireAndForget(
            map.flyTo(
              CameraOptions(
                center: Point(
                  coordinates: Position(position.longitude, position.latitude),
                ),
                zoom: zoom,
                bearing: 0.0,
                pitch: _pitch,
              ),
              MapAnimationOptions(duration: _motionMs(1000)),
            ),
            'fly to user location',
          );
        }

        _locateMode.value = LocateMode.centered;
        _announceNearbyPois(position);
      }
    } on TimeoutException {
      if (mounted && gen == _locateGeneration && _isMapVisibleAndForeground) {
        _showMessage(l10n.map_err_location_timeout);
      }
    } catch (e, st) {
      debugPrint('Locate-me failed: $e\n$st');
      if (mounted && gen == _locateGeneration && _isMapVisibleAndForeground) {
        _showMessage(l10n.map_err_get_location);
      }
    } finally {
      if (mounted && gen == _locateGeneration) _isLocating.value = false;
    }
  }

  static const int _kNearbyAnnounceMax = 3;
  static const double _kNearbyAnnounceRadiusMeters = 300;

  void _announce(String message) {
    if (!mounted) return;
    if (!MediaQuery.supportsAnnounceOf(context)) return;

    SemanticsService.sendAnnouncement(
      View.of(context),
      message,
      Directionality.of(context),
    );
  }

  void _announceNearbyPois(geo.Position userPosition) {
    if (!mounted) return;

    final l10n = ref.read(l10nProvider);
    final poiFilter = ref.read(poiFilterProvider);
    final allPois = campusPois[ref.read(campusProvider)] ?? [];

    final nearby = <({PoiMarker poi, double distanceMeters})>[];

    for (final poi in allPois) {
      if (!(poiFilter[poi.category] ?? true)) continue;

      final distanceMeters = geo.Geolocator.distanceBetween(
        userPosition.latitude,
        userPosition.longitude,
        poi.position.lat.toDouble(),
        poi.position.lng.toDouble(),
      );

      if (distanceMeters <= _kNearbyAnnounceRadiusMeters) {
        nearby.add((poi: poi, distanceMeters: distanceMeters));
      }
    }

    nearby.sort((a, b) => a.distanceMeters.compareTo(b.distanceMeters));

    final message = nearby.isEmpty
        ? l10n.map_nearby_announcement_empty
        : l10n.map_nearby_announcement(
            nearby
                .take(_kNearbyAnnounceMax)
                .map((entry) => entry.poi.localizedLabel(l10n))
                .join(', '),
          );

    _announce(message);
  }

  Future<void> _openInMapsApp(PoiMarker poi) async {
    // Apple Maps on iOS, Google Maps elsewhere.
    final lat = poi.position.lat;
    final lng = poi.position.lng;
    final uri = defaultTargetPlatform == TargetPlatform.iOS
        ? Uri.parse('https://maps.apple.com/?daddr=$lat,$lng&dirflg=w')
        : Uri.parse(
            'https://www.google.com/maps/dir/?api=1'
            '&destination=$lat,$lng&travelmode=walking',
          );

    try {
      final launched = await launcher.launchUrl(
        uri,
        mode: launcher.LaunchMode.externalApplication,
      );

      if (!mounted) return;

      if (!launched) {
        _showMessage(ref.read(l10nProvider).map_err_open_maps);
      }
    } catch (e, st) {
      debugPrint('Open maps failed: $e\n$st');
      if (!mounted) return;
      _showMessage(ref.read(l10nProvider).map_err_open_maps_detail);
    }
  }

  void _showMessage(
    String message, {
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    if (!mounted) return;
    showAppSnackBar(
      ScaffoldMessenger.of(context),
      Theme.of(context).colorScheme,
      message,
      actionLabel: actionLabel,
      onAction: onAction,
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(campusProvider, (previous, next) => _onCampusChanged(next));

    ref.listen(poiFilterProvider, (previous, next) => _onFilterChanged());

    ref.listen(mapFocusProvider, (previous, next) {
      if (next != null) _handleMapFocusRequest(next);
    });

    ref.listen(mapViewModeProvider, (previous, next) {
      if (previous == next) return;
      _fireAndForget(_applyViewMode(next), 'apply view mode');
    });

    ref.listen(activeTabProvider, (previous, next) {
      final isNowVisible = next == kMapTabIndex;
      final wasVisible = (previous ?? kMapTabIndex) == kMapTabIndex;

      if (isNowVisible == wasVisible) return;

      if (!isNowVisible) {
        _resetLocateMode();
        final map = _mapboxMap;
        if (map != null) {
          _fireAndForget(
            map.location.updateSettings(
              LocationComponentSettings(enabled: false),
            ),
            'disable location puck',
          );
        }
      } else if (_locationPuckEnabled) {
        _fireAndForget(_enableLocationPuck(), 'enable location puck');
      }
    });

    final double bottomInset = MediaQuery.paddingOf(context).bottom;
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;

    return ColoredBox(
      color: scheme.surface,
      child: SafeArea(
        bottom: false,
        child: Stack(
          children: [
            Listener(
              onPointerDown: (event) {
                FocusScope.of(context).unfocus();
                _searchBarKey.currentState?.dismissSearch();
                _tapDownPosition = event.localPosition;
                _tapTracker.down(
                  event.pointer,
                  event.localPosition.dx,
                  event.localPosition.dy,
                  event.timeStamp,
                );
              },
              onPointerMove: (event) {
                _tapTracker.move(event.pointer, event.timeStamp);
                _handleMapPointerMove(event);
              },
              onPointerUp: (event) {
                final isTap = _tapTracker.up(
                  event.pointer,
                  event.localPosition.dx,
                  event.localPosition.dy,
                );
                if (isTap) {
                  _fireAndForget(_handleMapTap(event.localPosition), 'map tap');
                }
              },
              onPointerCancel: (event) => _tapTracker.cancel(event.pointer),
              child: MapWidget(
                viewport: _initialViewport,
                viewportController: _viewportController,
                textureView: kAndroidMapTextureMode ? true : null,
                androidHostingMode: kAndroidMapTextureMode
                    // ignore: experimental_member_use
                    ? AndroidPlatformViewHostingMode.TLHC_VD
                    // ignore: experimental_member_use
                    : AndroidPlatformViewHostingMode.HC,
                onMapCreated: _onMapCreated,
                onStyleLoadedListener: _onStyleLoaded,
                onMapLoadErrorListener: _onMapLoadError,
                styleUri: _currentStyleUri ?? kCustomStyleLight,
              ),
            ),
            Positioned(
              top: 0,
              left: 16,
              right: 16,
              child: ListenableBuilder(
                listenable: Listenable.merge([
                  _styleLoadedNotifier,
                  _mapLoadFailedNotifier,
                  _searchHeaderHeight,
                ]),
                builder: (context, _) {
                  final statusTop =
                      kSearchBarTopOffset + _searchHeaderHeight.value + 8.0;
                  if (_mapLoadFailed) {
                    return Padding(
                      padding: EdgeInsets.only(top: statusTop),
                      child: Semantics(
                        liveRegion: true,
                        container: true,
                        child: GlassCard(
                          borderRadius: 16,
                          enableBlur: false,
                          border: Border.all(
                            color: scheme.error.withValues(alpha: 0.35),
                          ),
                          padding: const EdgeInsets.fromLTRB(14, 12, 8, 6),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  ExcludeSemantics(
                                    child: Icon(
                                      Icons.cloud_off_rounded,
                                      size: 20,
                                      color: scheme.error,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      l10n.map_err_load_failed,
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodyMedium,
                                    ),
                                  ),
                                ],
                              ),
                              Align(
                                alignment: AlignmentDirectional.centerEnd,
                                child: TextButton(
                                  style: TextButton.styleFrom(
                                    minimumSize: const Size(48, 48),
                                  ),
                                  onPressed: _retryMapLoad,
                                  child: Text(l10n.map_action_retry),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }
                  if (!_styleLoaded) {
                    return Padding(
                      padding: EdgeInsets.only(top: statusTop),
                      child: IgnorePointer(
                        child: Center(
                          child: Semantics(
                            label: l10n.common_loading,
                            child: GlassCard(
                              borderRadius: 20,
                              enableBlur: false,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 8,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator.adaptive(
                                      strokeWidth: 2,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    l10n.common_loading,
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelMedium,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  }
                  return const SizedBox.shrink();
                },
              ),
            ),
            Positioned(
              left: 16,
              bottom: kLocateButtonBottomOffset + bottomInset,
              child: Consumer(
                builder: (context, ref, _) {
                  final returnTab = ref.watch(mapReturnTabProvider);
                  if (returnTab != kTransitTabIndex) {
                    return const SizedBox.shrink();
                  }
                  return GlassCard(
                    borderRadius: 24,
                    enableBlur: false,
                    padding: EdgeInsets.zero,
                    semanticLabel: l10n.nav_transit,
                    onTap: () {
                      ref.read(mapReturnTabProvider.notifier).clear();
                      ref
                          .read(activeTabProvider.notifier)
                          .setActiveTab(kTransitTabIndex);
                    },
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 48),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        child: ExcludeSemantics(
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.adaptive.arrow_back,
                                size: 18,
                                color: scheme.primary,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                l10n.nav_transit,
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                  color: scheme.onSurface,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            // Kept in the Stack so the keyboard and search UI don't move it,
            // unlike Scaffold.floatingActionButton. Placed before MapSearchBar
            // so open search results paint and hit-test on top of it.
            Positioned(
              right: 16,
              bottom: kLocateButtonBottomOffset + bottomInset,
              child: CenterOnMeButton(
                isLocating: _isLocating,
                mode: _locateMode,
                onPressed: _onLocatePressed,
              ),
            ),
            Positioned(
              top: kSearchBarTopOffset,
              left: 16,
              right: 16,
              child: MapSearchBar(
                key: _searchBarKey,
                campuses: campuses,
                onCampusSelected: _onCampusSelected,
                allCampusPois: campusPois,
                onHeaderHeightChanged: (h) {
                  if ((h - _searchHeaderHeight.value).abs() > 1.0 && mounted) {
                    _searchHeaderHeight.value = h;
                  }
                },
                onPoiSelected: (poi, campusIndex) {
                  ref.read(mapReturnTabProvider.notifier).clear();
                  _onPoiSearched(poi, campusIndex);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
