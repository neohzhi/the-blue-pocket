import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:the_blue_pocket/features/transit/data/route_registry.dart';
import 'package:the_blue_pocket/l10n/l10n.dart';

/// Zones shown as chips on the Transit screen, in display order.
/// The strings match `RouteDefinition.hub` values.
const List<String> kTransitZones = [
  'Pauh Putra',
  'Kangar',
  'Uniciti',
  'Simpang Empat',
  'Others',
];

const String kDefaultTransitZone = 'Pauh Putra';

String _pauhPutraZoneLabel(AppLocalizations l10n) => l10n.campus_pauh_putra;
String _kangarZoneLabel(AppLocalizations l10n) => l10n.campus_kangar;
String _unicitiZoneLabel(AppLocalizations l10n) => l10n.campus_unicity;
String _simpangEmpatZoneLabel(AppLocalizations l10n) =>
    l10n.campus_simpang_empat;
String _othersZoneLabel(AppLocalizations l10n) => l10n.campus_others;

/// Display name resolver for each zone. The one place the zone strings are
/// mapped to labels; the Transit screen and the route picker both read it.
/// The zone strings themselves are also what is persisted, so they must not
/// be renamed.
const Map<String, L10nText> kTransitZoneLabels = {
  'Pauh Putra': _pauhPutraZoneLabel,
  'Kangar': _kangarZoneLabel,
  'Uniciti': _unicitiZoneLabel,
  'Simpang Empat': _simpangEmpatZoneLabel,
  'Others': _othersZoneLabel,
};

/// Display name for [zone] in the current language, or the raw zone string if
/// it has no registered label.
String transitZoneLabel(AppLocalizations l10n, String zone) =>
    kTransitZoneLabels[zone]?.call(l10n) ?? zone;

class TransitSelection {
  const TransitSelection({this.zone = kDefaultTransitZone, this.routeId});

  final String zone;

  /// `null` means "first route in the zone".
  final String? routeId;

  @override
  bool operator ==(Object other) =>
      other is TransitSelection &&
      other.zone == zone &&
      other.routeId == routeId;

  @override
  int get hashCode => Object.hash(zone, routeId);
}

class TransitSelectionNotifier extends Notifier<TransitSelection> {
  static const _zoneKey = 'transit_selected_zone';
  static const _routeKey = 'transit_selected_route_id';

  @override
  TransitSelection build() => const TransitSelection();

  /// Loads the saved selection. Unknown zones or route ids (for example
  /// after a timetable update removed a route) fall back to the defaults.
  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final zone = prefs.getString(_zoneKey);
      final routeId = prefs.getString(_routeKey);

      final validZone = zone != null && kTransitZones.contains(zone)
          ? zone
          : null;
      final validRoute =
          routeId != null && allRoutes.any((r) => r.id == routeId)
          ? routeId
          : null;

      if (validZone == null) return;

      state = TransitSelection(zone: validZone, routeId: validRoute);
    } catch (_) {
      // Keep defaults; a failed read must never block app start.
    }
  }

  void selectZone(String zone) {
    if (!kTransitZones.contains(zone)) return;
    _set(TransitSelection(zone: zone));
  }

  void select({required String zone, required String? routeId}) {
    if (!kTransitZones.contains(zone)) return;
    _set(TransitSelection(zone: zone, routeId: routeId));
  }

  void selectRoute(String routeId) {
    _set(TransitSelection(zone: state.zone, routeId: routeId));
  }

  Future<void> _writeTail = Future<void>.value();

  void _set(TransitSelection next) {
    if (state == next) return;
    state = next;
    final run = _writeTail.then((_) => _persist(next));
    _writeTail = run.then<void>((_) {}, onError: (Object _) {});
  }

  Future<void> _persist(TransitSelection value) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_zoneKey, value.zone);
      if (value.routeId == null) {
        await prefs.remove(_routeKey);
      } else {
        await prefs.setString(_routeKey, value.routeId!);
      }
    } catch (_) {
      // Persisting is best effort.
    }
  }
}

final transitSelectionProvider =
    NotifierProvider<TransitSelectionNotifier, TransitSelection>(
      TransitSelectionNotifier.new,
    );
