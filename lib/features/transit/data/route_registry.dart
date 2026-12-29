import 'package:the_blue_pocket/features/transit/data/route_models.dart';
import 'package:the_blue_pocket/l10n/l10n.dart';
import 'package:the_blue_pocket/shared/campus/place_id.dart';

export 'package:the_blue_pocket/features/transit/data/route_models.dart';

// =============================================================================
// Every bus route in one place.
//
// Source: UniMAP bus schedule SA 2026/2027 (JHEP UniMAP).
//   1. Laluan A, B, C - sheets A, B and C.
//   2. Hostel routes  - one PERGI table per route; the matching BALIK table
//                       is the return route.
//
// All routes are treated the same: each has a hub (the zone it is listed
// under), an ordered stop list and a timetable. There is no loop/shuttle
// distinction anywhere in the app or the widget.
// =============================================================================

abstract final class _RouteCopy {
  static String a(AppLocalizations l) => l.transit_route_a;
  static String b(AppLocalizations l) => l.transit_route_b;
  static String c(AppLocalizations l) => l.transit_route_c;
  static String cReturn(AppLocalizations l) => l.transit_route_c_return;
  static String cmartPauhPutra(AppLocalizations l) =>
      l.transit_route_cmart_pauh_putra;
  static String ikomUniciti(AppLocalizations l) => l.transit_route_ikom_uniciti;
  static String ircPusatSukan(AppLocalizations l) =>
      l.transit_route_irc_pusat_sukan;
  static String kangarJayaSimpang4(AppLocalizations l) =>
      l.transit_route_kangar_jaya_simpang_4;
  static String kangarJayaUniciti(AppLocalizations l) =>
      l.transit_route_kangar_jaya_uniciti;
  static String kangarJayaWangulu(AppLocalizations l) =>
      l.transit_route_kangar_jaya_wangulu;
  static String kubangGajahSimpang4(AppLocalizations l) =>
      l.transit_route_kubang_gajah_simpang_4;
  static String kubangGajahWangulu(AppLocalizations l) =>
      l.transit_route_kubang_gajah_wangulu;
  static String pauhPutraCmart(AppLocalizations l) =>
      l.transit_route_pauh_putra_cmart;
  static String pauhPutraSimpang4(AppLocalizations l) =>
      l.transit_route_pauh_putra_simpang_4;
  static String pauhPutraUniciti(AppLocalizations l) =>
      l.transit_route_pauh_putra_uniciti;
  static String pauhPutraWangulu(AppLocalizations l) =>
      l.transit_route_pauh_putra_wangulu;
  static String pfiPusatSukan(AppLocalizations l) =>
      l.transit_route_pfi_pusat_sukan;
  static String pusatSukanIrc(AppLocalizations l) =>
      l.transit_route_pusat_sukan_irc;
  static String pusatSukanPfi(AppLocalizations l) =>
      l.transit_route_pusat_sukan_pfi;
  static String simpang4KangarJaya(AppLocalizations l) =>
      l.transit_route_simpang_4_kangar_jaya;
  static String simpang4KubangGajah(AppLocalizations l) =>
      l.transit_route_simpang_4_kubang_gajah;
  static String simpang4PauhPutra(AppLocalizations l) =>
      l.transit_route_simpang_4_pauh_putra;
  static String unicitiIkom(AppLocalizations l) => l.transit_route_uniciti_ikom;
  static String unicitiKangarJaya(AppLocalizations l) =>
      l.transit_route_uniciti_kangar_jaya;
  static String unicitiPauhPutra(AppLocalizations l) =>
      l.transit_route_uniciti_pauh_putra;
  static String wanguluKangarJaya(AppLocalizations l) =>
      l.transit_route_wangulu_kangar_jaya;
  static String wanguluKubangGajah(AppLocalizations l) =>
      l.transit_route_wangulu_kubang_gajah;
  static String wanguluPauhPutra(AppLocalizations l) =>
      l.transit_route_wangulu_pauh_putra;
}

// -----------------------------------------------------------------------------
// Routes from the Pauh Putra campus terminal (Laluan A, B, C)
// -----------------------------------------------------------------------------

// Source: UniMAP bus schedule SA 2026/2027 (JHEP UniMAP), sheets A, B and C.

const List<RouteStop> _routeAStops = [
  RouteStop(PlaceId.busTerminalPauh, 0),
  RouteStop(PlaceId.dk, 5),
  RouteStop(PlaceId.fkten, 10),
  RouteStop(PlaceId.dewanIlmu, 15),
  RouteStop(PlaceId.ptsfp, 20),
  RouteStop(PlaceId.fktmFkte, 25),
];

const List<RouteStop> _routeBStops = [
  RouteStop(PlaceId.busTerminalPauh, 0),
  RouteStop(PlaceId.fktmFkte, 5),
  RouteStop(PlaceId.ptsfp, 10),
  RouteStop(PlaceId.dewanIlmu, 15),
  RouteStop(PlaceId.fkten, 20),
  RouteStop(PlaceId.dk, 25),
];

const List<RouteStop> _routeIRCStops = [
  RouteStop(PlaceId.irc, 0),
  RouteStop(PlaceId.ptsfp, 5),
  RouteStop(PlaceId.fkten, 10),
  RouteStop(PlaceId.fktmFkte, 15),
  RouteStop(PlaceId.dk, 20),
  RouteStop(PlaceId.busTerminalPauh, 25),
];

final List<RouteStop> _routeIRCReturnStops = reverseStops(_routeIRCStops);

final List<RouteDefinition> _campusRoutes = [
  // Laluan A and B run Monday-Friday only ("Isnin hingga Jumaat sahaja").
  RouteDefinition.timetabled(
    id: 'laluan_a',
    name: _RouteCopy.a,
    hub: 'Pauh Putra',
    stops: _routeAStops,
    hasFridayBreak: true,
    departures: [
      DepartureRule(
        kMonToFri,
        intervalTimes(startMin: 7 * 60 + 30, endMin: 20 * 60, interval: 30),
      ),
    ],
  ),
  RouteDefinition.timetabled(
    id: 'laluan_b',
    name: _RouteCopy.b,
    hub: 'Pauh Putra',
    stops: _routeBStops,
    hasFridayBreak: true,
    departures: [
      DepartureRule(
        kMonToFri,
        intervalTimes(startMin: 7 * 60 + 30, endMin: 19 * 60, interval: 30),
      ),
    ],
  ),
  RouteDefinition.timetabled(
    id: 'laluan_c',
    returnRouteId: 'laluan_c_return',
    name: _RouteCopy.c,
    hub: 'Pauh Putra',
    stops: _routeIRCStops,
    hasFridayBreak: true,
    departures: [
      DepartureRule(kMonToFri, [
        hm(7, 30),
        hm(8, 30),
        hm(9, 30),
        hm(10, 30),
        hm(11, 30),
        hm(12, 30),
        hm(14, 30),
        hm(15, 0),
        hm(16, 30),
        hm(18, 30),
        hm(19, 30),
        hm(20, 30),
      ]),
    ],
  ),
  RouteDefinition.timetabled(
    id: 'laluan_c_return',
    returnRouteId: 'laluan_c',
    name: _RouteCopy.cReturn,
    hub: 'Pauh Putra',
    stops: _routeIRCReturnStops,
    hasFridayBreak: true,
    departures: [
      DepartureRule(kMonToFri, [
        hm(10, 0),
        hm(12, 0),
        hm(14, 0),
        hm(15, 0),
        hm(16, 0),
        hm(19, 0),
        hm(22, 0),
      ]),
    ],
  ),
];

// -----------------------------------------------------------------------------
// Routes between hostels and campus
// -----------------------------------------------------------------------------

// Source: UniMAP bus schedule SA 2026/2027 (JHEP UniMAP). Each sheet's PERGI
// table is the `from` route; its BALIK table is the return route. Stop offsets
// come from the sheet's stop table; the return direction mirrors them.
// Laluan F stop times (12:00 -> 12:45 -> 1:00 PM) come from the official page;
// its banner says 45 min but IKOM Jejawi is shown at +60.

const List<RouteStop> _pauhPutraCmartStops = [
  RouteStop(PlaceId.busTerminalPauh, 0),
  RouteStop(PlaceId.dewanIlmu, 5),
  RouteStop(PlaceId.irc, 10),
  RouteStop(PlaceId.cmart, 20),
];

final List<RouteStop> _pauhPutraCmartReturnStops = reverseStops(
  _pauhPutraCmartStops,
);

const List<RouteStop> _unicitiPauhPutraStops = [
  RouteStop(PlaceId.kpua, 0),
  RouteStop(PlaceId.ptsfp, 60),
  RouteStop(PlaceId.fkten, 65),
  RouteStop(PlaceId.fktmFkte, 70),
  RouteStop(PlaceId.dk, 75),
  RouteStop(PlaceId.busTerminalPauh, 80),
];

final List<RouteStop> _unicitiPauhPutraReturnStops = reverseStops(
  _unicitiPauhPutraStops,
);

const List<RouteStop> _unicitiIkomStops = [
  RouteStop(PlaceId.kpua, 0),
  RouteStop(PlaceId.dragonMuhibbah, 45),
  RouteStop(PlaceId.kppj1, 60),
];

final List<RouteStop> _unicitiIkomReturnStops = reverseStops(_unicitiIkomStops);

const List<RouteStop> _unicitiKangarJayaStops = [
  RouteStop(PlaceId.kpua, 0),
  RouteStop(PlaceId.kangarJaya, 60),
];

final List<RouteStop> _unicitiKangarJayaReturnStops = reverseStops(
  _unicitiKangarJayaStops,
);

const List<RouteStop> _simpang4PauhPutraStops = [
  RouteStop(PlaceId.kptaab, 0),
  RouteStop(PlaceId.ptsfp, 40),
  RouteStop(PlaceId.fkten, 45),
  RouteStop(PlaceId.fktmFkte, 50),
  RouteStop(PlaceId.dk, 55),
  RouteStop(PlaceId.busTerminalPauh, 60),
];

final List<RouteStop> _simpang4PauhPutraReturnStops = reverseStops(
  _simpang4PauhPutraStops,
);

const List<RouteStop> _simpang4KubangGajahStops = [
  RouteStop(PlaceId.kptaab, 0),
  RouteStop(PlaceId.dragonMuhibbah, 20),
  RouteStop(PlaceId.dewanKg, 30),
];

final List<RouteStop> _simpang4KubangGajahReturnStops = reverseStops(
  _simpang4KubangGajahStops,
);

const List<RouteStop> _simpang4KangarJayaStops = [
  RouteStop(PlaceId.kptaab, 0),
  RouteStop(PlaceId.kangarJaya, 15),
];

final List<RouteStop> _simpang4KangarJayaReturnStops = reverseStops(
  _simpang4KangarJayaStops,
);

const List<RouteStop> _wanguluPauhPutraStops = [
  RouteStop(PlaceId.kptag, 0),
  RouteStop(PlaceId.ptsfp, 40),
  RouteStop(PlaceId.fkten, 45),
  RouteStop(PlaceId.fktmFkte, 50),
  RouteStop(PlaceId.dk, 55),
  RouteStop(PlaceId.busTerminalPauh, 60),
];

final List<RouteStop> _wanguluPauhPutraReturnStops = reverseStops(
  _wanguluPauhPutraStops,
);

const List<RouteStop> _wanguluKubangGajahStops = [
  RouteStop(PlaceId.kptag, 0),
  RouteStop(PlaceId.dragonMuhibbah, 20),
  RouteStop(PlaceId.dewanKg, 30),
];

final List<RouteStop> _wanguluKubangGajahReturnStops = reverseStops(
  _wanguluKubangGajahStops,
);

const List<RouteStop> _wanguluKangarJayaStops = [
  RouteStop(PlaceId.kptag, 0),
  RouteStop(PlaceId.kangarJaya, 20),
];

final List<RouteStop> _wanguluKangarJayaReturnStops = reverseStops(
  _wanguluKangarJayaStops,
);

const List<RouteStop> _pfiPusatSukanStops = [
  RouteStop(PlaceId.busTerminalPauh, 0),
  RouteStop(PlaceId.pusatSukan, 10),
];

final List<RouteStop> _pfiPusatSukanReturnStops = reverseStops(
  _pfiPusatSukanStops,
);

const List<RouteStop> _ircPusatSukanStops = [
  RouteStop(PlaceId.irc, 0),
  RouteStop(PlaceId.bumita, 5),
  RouteStop(PlaceId.pusatSukan, 10),
];

final List<RouteStop> _ircPusatSukanReturnStops = reverseStops(
  _ircPusatSukanStops,
);

// Pauh Putra routes
final List<RouteDefinition> _pauhPutraRoutes = [
  RouteDefinition.timetabled(
    id: 'pauh_putra_wangulu',
    returnRouteId: 'wangulu_pauh_putra',
    name: _RouteCopy.pauhPutraWangulu,
    hub: 'Pauh Putra',
    stops: _wanguluPauhPutraReturnStops,
    hasFridayBreak: true,
    departures: [
      DepartureRule(kMonToFri, [
        hm(10, 30),
        hm(12, 30),
        hm(14, 30),
        hm(16, 30),
        hm(19, 0),
        hm(23, 0),
      ]),
    ],
  ),
  RouteDefinition.timetabled(
    id: 'pauh_putra_simpang_4',
    returnRouteId: 'simpang_4_pauh_putra',
    name: _RouteCopy.pauhPutraSimpang4,
    hub: 'Pauh Putra',
    stops: _simpang4PauhPutraReturnStops,
    hasFridayBreak: true,
    departures: [
      DepartureRule(kMonToFri, [
        hm(10, 30),
        hm(12, 30),
        hm(14, 30),
        hm(16, 30),
        hm(19, 0),
        hm(23, 0),
      ]),
    ],
  ),
  RouteDefinition.timetabled(
    id: 'pauh_putra_uniciti',
    returnRouteId: 'uniciti_pauh_putra',
    name: _RouteCopy.pauhPutraUniciti,
    hub: 'Pauh Putra',
    stops: _unicitiPauhPutraReturnStops,
    hasFridayBreak: true,
    departures: [
      DepartureRule(kMonToFri, [hm(12, 30), hm(19, 0), hm(23, 0)]),
    ],
  ),
  RouteDefinition.timetabled(
    id: 'pauh_putra_cmart',
    returnRouteId: 'cmart_pauh_putra',
    name: _RouteCopy.pauhPutraCmart,
    hub: 'Pauh Putra',
    stops: _pauhPutraCmartStops,
    hasFridayBreak: false,
    departures: [
      DepartureRule(
        {DateTime.wednesday, DateTime.friday, DateTime.sunday},
        [hm(18, 0)],
      ),
    ],
  ),
  RouteDefinition.timetabled(
    id: 'irc_pusat_sukan',
    returnRouteId: 'pusat_sukan_irc',
    name: _RouteCopy.ircPusatSukan,
    hub: 'Pauh Putra',
    stops: _ircPusatSukanStops,
    hasFridayBreak: false,
    departures: [
      DepartureRule(kSatSun, [hm(8, 0)]),
      DepartureRule(kEveryDay, [hm(17, 0)]),
    ],
  ),
  RouteDefinition.timetabled(
    id: 'pusat_sukan_irc',
    returnRouteId: 'irc_pusat_sukan',
    name: _RouteCopy.pusatSukanIrc,
    hub: 'Pauh Putra',
    stops: _ircPusatSukanReturnStops,
    hasFridayBreak: false,
    departures: [
      DepartureRule(kSatSun, [hm(10, 0)]),
      DepartureRule(kEveryDay, [hm(19, 0)]),
    ],
  ),
  RouteDefinition.timetabled(
    id: 'pfi_pusat_sukan',
    returnRouteId: 'pusat_sukan_pfi',
    name: _RouteCopy.pfiPusatSukan,
    hub: 'Pauh Putra',
    stops: _pfiPusatSukanStops,
    hasFridayBreak: false,
    departures: [
      DepartureRule(kSatSun, [hm(8, 0)]),
      DepartureRule(kEveryDay, [hm(17, 0)]),
    ],
  ),
  RouteDefinition.timetabled(
    id: 'pusat_sukan_pfi',
    returnRouteId: 'pfi_pusat_sukan',
    name: _RouteCopy.pusatSukanPfi,
    hub: 'Pauh Putra',
    stops: _pfiPusatSukanReturnStops,
    hasFridayBreak: false,
    departures: [
      DepartureRule(kSatSun, [hm(10, 0)]),
      DepartureRule(kEveryDay, [hm(19, 0)]),
    ],
  ),
];

// Uniciti routes
final List<RouteDefinition> _unicitiRoutes = [
  RouteDefinition.timetabled(
    id: 'uniciti_pauh_putra',
    returnRouteId: 'pauh_putra_uniciti',
    name: _RouteCopy.unicitiPauhPutra,
    hub: 'Uniciti',
    stops: _unicitiPauhPutraStops,
    hasFridayBreak: true,
    departures: [
      DepartureRule(kMonToFri, [hm(7, 15), hm(16, 0), hm(19, 30)]),
    ],
  ),
  RouteDefinition.timetabled(
    id: 'uniciti_ikom',
    returnRouteId: 'ikom_uniciti',
    name: _RouteCopy.unicitiIkom,
    hub: 'Uniciti',
    stops: _unicitiIkomStops,
    hasFridayBreak: false,
    departures: [
      DepartureRule(kMonToThu, [hm(7, 0)]),
      DepartureRule({DateTime.friday}, [hm(8, 0)]),
      DepartureRule({DateTime.monday, DateTime.wednesday}, [hm(12, 0)]),
    ],
  ),
  RouteDefinition.timetabled(
    id: 'uniciti_kangar_jaya',
    returnRouteId: 'kangar_jaya_uniciti',
    name: _RouteCopy.unicitiKangarJaya,
    hub: 'Uniciti',
    stops: _unicitiKangarJayaStops,
    hasFridayBreak: false,
    departures: [
      DepartureRule({DateTime.friday, DateTime.sunday}, [hm(18, 0)]),
    ],
  ),
];

// Kangar routes
final List<RouteDefinition> _kangarRoutes = [
  RouteDefinition.timetabled(
    id: 'wangulu_pauh_putra',
    returnRouteId: 'pauh_putra_wangulu',
    name: _RouteCopy.wanguluPauhPutra,
    hub: 'Kangar',
    stops: _wanguluPauhPutraStops,
    hasFridayBreak: true,
    departures: [
      DepartureRule(kMonToFri, [
        hm(7, 15),
        hm(9, 15),
        hm(11, 15),
        hm(13, 15),
        hm(15, 15),
        hm(17, 0),
        hm(20, 0),
      ]),
    ],
  ),
  RouteDefinition.timetabled(
    id: 'wangulu_kubang_gajah',
    returnRouteId: 'kubang_gajah_wangulu',
    name: _RouteCopy.wanguluKubangGajah,
    hub: 'Kangar',
    stops: _wanguluKubangGajahStops,
    hasFridayBreak: true,
    departures: [
      DepartureRule(kMonToFri, [
        hm(7, 15),
        hm(8, 15),
        hm(9, 15),
        hm(10, 15),
        hm(11, 15),
        hm(12, 15),
        hm(13, 15),
        hm(14, 15),
        hm(15, 15),
        hm(16, 15),
      ]),
    ],
  ),
  RouteDefinition.timetabled(
    id: 'kubang_gajah_wangulu',
    returnRouteId: 'wangulu_kubang_gajah',
    name: _RouteCopy.kubangGajahWangulu,
    hub: 'Kangar',
    stops: _wanguluKubangGajahReturnStops,
    hasFridayBreak: true,
    departures: [
      DepartureRule(kMonToFri, [
        hm(9, 30),
        hm(10, 30),
        hm(11, 30),
        hm(12, 30),
        hm(14, 30),
        hm(15, 30),
        hm(16, 30),
        hm(17, 30),
        hm(18, 30),
        hm(19, 30),
      ]),
    ],
  ),
  RouteDefinition.timetabled(
    id: 'wangulu_kangar_jaya',
    returnRouteId: 'kangar_jaya_wangulu',
    name: _RouteCopy.wanguluKangarJaya,
    hub: 'Kangar',
    stops: _wanguluKangarJayaStops,
    hasFridayBreak: false,
    departures: [
      DepartureRule(kSatSun, [hm(20, 0)]),
    ],
  ),
  RouteDefinition.timetabled(
    id: 'ikom_uniciti',
    returnRouteId: 'uniciti_ikom',
    name: _RouteCopy.ikomUniciti,
    hub: 'Kangar',
    stops: _unicitiIkomReturnStops,
    hasFridayBreak: false,
    departures: [
      DepartureRule({DateTime.friday}, [hm(12, 0)]),
      DepartureRule(kMonToThu, [hm(13, 0), hm(17, 0)]),
    ],
  ),
  RouteDefinition.timetabled(
    id: 'kubang_gajah_simpang_4',
    returnRouteId: 'simpang_4_kubang_gajah',
    name: _RouteCopy.kubangGajahSimpang4,
    hub: 'Kangar',
    stops: _simpang4KubangGajahReturnStops,
    hasFridayBreak: true,
    departures: [
      DepartureRule(kMonToFri, [
        hm(9, 30),
        hm(10, 30),
        hm(11, 30),
        hm(12, 30),
        hm(13, 30),
        hm(14, 30),
        hm(15, 30),
        hm(16, 30),
        hm(17, 30),
        hm(18, 30),
        hm(19, 30),
      ]),
    ],
  ),
];

// Simpang Empat routes
final List<RouteDefinition> _simpangEmpatRoutes = [
  RouteDefinition.timetabled(
    id: 'simpang_4_pauh_putra',
    returnRouteId: 'pauh_putra_simpang_4',
    name: _RouteCopy.simpang4PauhPutra,
    hub: 'Simpang Empat',
    stops: _simpang4PauhPutraStops,
    hasFridayBreak: true,
    departures: [
      DepartureRule(kMonToFri, [
        hm(7, 15),
        hm(9, 15),
        hm(11, 15),
        hm(13, 15),
        hm(15, 15),
        hm(17, 0),
        hm(20, 0),
      ]),
    ],
  ),
  RouteDefinition.timetabled(
    id: 'simpang_4_kubang_gajah',
    returnRouteId: 'kubang_gajah_simpang_4',
    name: _RouteCopy.simpang4KubangGajah,
    hub: 'Simpang Empat',
    stops: _simpang4KubangGajahStops,
    hasFridayBreak: true,
    departures: [
      DepartureRule(kMonToFri, [
        hm(7, 15),
        hm(8, 15),
        hm(9, 15),
        hm(10, 15),
        hm(11, 15),
        hm(12, 20),
        hm(13, 15),
        hm(14, 15),
        hm(15, 15),
        hm(16, 15),
      ]),
    ],
  ),
  RouteDefinition.timetabled(
    id: 'simpang_4_kangar_jaya',
    returnRouteId: 'kangar_jaya_simpang_4',
    name: _RouteCopy.simpang4KangarJaya,
    hub: 'Simpang Empat',
    stops: _simpang4KangarJayaStops,
    hasFridayBreak: false,
    departures: [
      DepartureRule(kSatSun, [hm(20, 0)]),
    ],
  ),
];

// Others routes
final List<RouteDefinition> _othersRoutes = [
  RouteDefinition.timetabled(
    id: 'kangar_jaya_wangulu',
    returnRouteId: 'wangulu_kangar_jaya',
    name: _RouteCopy.kangarJayaWangulu,
    hub: 'Others',
    stops: _wanguluKangarJayaReturnStops,
    hasFridayBreak: false,
    departures: [
      DepartureRule(kSatSun, [hm(22, 0)]),
    ],
  ),
  RouteDefinition.timetabled(
    id: 'kangar_jaya_uniciti',
    returnRouteId: 'uniciti_kangar_jaya',
    name: _RouteCopy.kangarJayaUniciti,
    hub: 'Others',
    stops: _unicitiKangarJayaReturnStops,
    hasFridayBreak: false,
    departures: [
      DepartureRule({DateTime.friday, DateTime.sunday}, [hm(22, 30)]),
    ],
  ),
  RouteDefinition.timetabled(
    id: 'kangar_jaya_simpang_4',
    returnRouteId: 'simpang_4_kangar_jaya',
    name: _RouteCopy.kangarJayaSimpang4,
    hub: 'Others',
    stops: _simpang4KangarJayaReturnStops,
    hasFridayBreak: false,
    departures: [
      DepartureRule(kSatSun, [hm(22, 0)]),
    ],
  ),
  RouteDefinition.timetabled(
    id: 'cmart_pauh_putra',
    returnRouteId: 'pauh_putra_cmart',
    name: _RouteCopy.cmartPauhPutra,
    hub: 'Others',
    stops: _pauhPutraCmartReturnStops,
    hasFridayBreak: false,
    departures: [
      DepartureRule(
        {DateTime.wednesday, DateTime.friday, DateTime.sunday},
        [hm(22, 30)],
      ),
    ],
  ),
];

final List<RouteDefinition> _hostelRoutes = [
  ..._pauhPutraRoutes,
  ..._unicitiRoutes,
  ..._kangarRoutes,
  ..._simpangEmpatRoutes,
  ..._othersRoutes,
];

// -----------------------------------------------------------------------------
// Registry
// -----------------------------------------------------------------------------

final List<RouteDefinition> allRoutes = [..._campusRoutes, ..._hostelRoutes];
