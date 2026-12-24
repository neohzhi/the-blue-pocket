import 'package:the_blue_pocket/features/transit/data/route_models.dart';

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

// -----------------------------------------------------------------------------
// Routes from the Pauh Putra campus terminal (Laluan A, B, C)
// -----------------------------------------------------------------------------

// Source: UniMAP bus schedule SA 2026/2027 (JHEP UniMAP), sheets A, B and C.

const List<RouteStop> _routeAStops = [
  RouteStop('place_bus_terminal_pauh', 0),
  RouteStop('place_dk', 5),
  RouteStop('place_fkten', 10),
  RouteStop('place_dewan_ilmu', 15),
  RouteStop('place_ptsfp', 20),
  RouteStop('place_fktm_fkte', 25),
];

const List<RouteStop> _routeBStops = [
  RouteStop('place_bus_terminal_pauh', 0),
  RouteStop('place_fktm_fkte', 5),
  RouteStop('place_ptsfp', 10),
  RouteStop('place_dewan_ilmu', 15),
  RouteStop('place_fkten', 20),
  RouteStop('place_dk', 25),
];

const List<RouteStop> _routeIRCStops = [
  RouteStop('place_irc', 0),
  RouteStop('place_ptsfp', 5),
  RouteStop('place_fkten', 10),
  RouteStop('place_fktm_fkte', 15),
  RouteStop('place_dk', 20),
  RouteStop('place_bus_terminal_pauh', 25),
];

final List<RouteStop> _routeIRCReturnStops = reverseStops(_routeIRCStops);

final List<RouteDefinition> _campusRoutes = [
  // Laluan A and B run Monday-Friday only ("Isnin hingga Jumaat sahaja").
  RouteDefinition.timetabled(
    id: 'laluan_a',
    nameKey: 'transit_route_a',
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
    nameKey: 'transit_route_b',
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
    nameKey: 'transit_route_c',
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
    nameKey: 'transit_route_c_return',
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
  RouteStop('place_bus_terminal_pauh', 0),
  RouteStop('place_dewan_ilmu', 5),
  RouteStop('place_irc', 10),
  RouteStop('place_cmart', 20),
];

final List<RouteStop> _pauhPutraCmartReturnStops = reverseStops(
  _pauhPutraCmartStops,
);

const List<RouteStop> _unicitiPauhPutraStops = [
  RouteStop('place_kpua', 0),
  RouteStop('place_ptsfp', 60),
  RouteStop('place_fkten', 65),
  RouteStop('place_fktm_fkte', 70),
  RouteStop('place_dk', 75),
  RouteStop('place_bus_terminal_pauh', 80),
];

final List<RouteStop> _unicitiPauhPutraReturnStops = reverseStops(
  _unicitiPauhPutraStops,
);

const List<RouteStop> _unicitiIkomStops = [
  RouteStop('place_kpua', 0),
  RouteStop('place_dragon_muhibbah', 45),
  RouteStop('place_kppj_1', 60),
];

final List<RouteStop> _unicitiIkomReturnStops = reverseStops(_unicitiIkomStops);

const List<RouteStop> _unicitiKangarJayaStops = [
  RouteStop('place_kpua', 0),
  RouteStop('place_kangar_jaya', 60),
];

final List<RouteStop> _unicitiKangarJayaReturnStops = reverseStops(
  _unicitiKangarJayaStops,
);

const List<RouteStop> _simpang4PauhPutraStops = [
  RouteStop('place_kptaab', 0),
  RouteStop('place_ptsfp', 40),
  RouteStop('place_fkten', 45),
  RouteStop('place_fktm_fkte', 50),
  RouteStop('place_dk', 55),
  RouteStop('place_bus_terminal_pauh', 60),
];

final List<RouteStop> _simpang4PauhPutraReturnStops = reverseStops(
  _simpang4PauhPutraStops,
);

const List<RouteStop> _simpang4KubangGajahStops = [
  RouteStop('place_kptaab', 0),
  RouteStop('place_dragon_muhibbah', 20),
  RouteStop('place_dewan_kg', 30),
];

final List<RouteStop> _simpang4KubangGajahReturnStops = reverseStops(
  _simpang4KubangGajahStops,
);

const List<RouteStop> _simpang4KangarJayaStops = [
  RouteStop('place_kptaab', 0),
  RouteStop('place_kangar_jaya', 15),
];

final List<RouteStop> _simpang4KangarJayaReturnStops = reverseStops(
  _simpang4KangarJayaStops,
);

const List<RouteStop> _wanguluPauhPutraStops = [
  RouteStop('place_kptag', 0),
  RouteStop('place_ptsfp', 40),
  RouteStop('place_fkten', 45),
  RouteStop('place_fktm_fkte', 50),
  RouteStop('place_dk', 55),
  RouteStop('place_bus_terminal_pauh', 60),
];

final List<RouteStop> _wanguluPauhPutraReturnStops = reverseStops(
  _wanguluPauhPutraStops,
);

const List<RouteStop> _wanguluKubangGajahStops = [
  RouteStop('place_kptag', 0),
  RouteStop('place_dragon_muhibbah', 20),
  RouteStop('place_dewan_kg', 30),
];

final List<RouteStop> _wanguluKubangGajahReturnStops = reverseStops(
  _wanguluKubangGajahStops,
);

const List<RouteStop> _wanguluKangarJayaStops = [
  RouteStop('place_kptag', 0),
  RouteStop('place_kangar_jaya', 20),
];

final List<RouteStop> _wanguluKangarJayaReturnStops = reverseStops(
  _wanguluKangarJayaStops,
);

const List<RouteStop> _pfiPusatSukanStops = [
  RouteStop('place_bus_terminal_pauh', 0),
  RouteStop('place_pusat_sukan', 10),
];

final List<RouteStop> _pfiPusatSukanReturnStops = reverseStops(
  _pfiPusatSukanStops,
);

const List<RouteStop> _ircPusatSukanStops = [
  RouteStop('place_irc', 0),
  RouteStop('place_bumita', 5),
  RouteStop('place_pusat_sukan', 10),
];

final List<RouteStop> _ircPusatSukanReturnStops = reverseStops(
  _ircPusatSukanStops,
);

// Pauh Putra routes
final List<RouteDefinition> _pauhPutraRoutes = [
  RouteDefinition.timetabled(
    id: 'pauh_putra_wangulu',
    returnRouteId: 'wangulu_pauh_putra',
    nameKey: 'transit_route_pauh_putra_wangulu',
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
    nameKey: 'transit_route_pauh_putra_simpang_4',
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
    nameKey: 'transit_route_pauh_putra_uniciti',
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
    nameKey: 'transit_route_pauh_putra_cmart',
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
    nameKey: 'transit_route_irc_pusat_sukan',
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
    nameKey: 'transit_route_pusat_sukan_irc',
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
    nameKey: 'transit_route_pfi_pusat_sukan',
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
    nameKey: 'transit_route_pusat_sukan_pfi',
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
    nameKey: 'transit_route_uniciti_pauh_putra',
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
    nameKey: 'transit_route_uniciti_ikom',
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
    nameKey: 'transit_route_uniciti_kangar_jaya',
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
    nameKey: 'transit_route_wangulu_pauh_putra',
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
    nameKey: 'transit_route_wangulu_kubang_gajah',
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
    nameKey: 'transit_route_kubang_gajah_wangulu',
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
    nameKey: 'transit_route_wangulu_kangar_jaya',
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
    nameKey: 'transit_route_ikom_uniciti',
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
    nameKey: 'transit_route_kubang_gajah_simpang_4',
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
    nameKey: 'transit_route_simpang_4_pauh_putra',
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
    nameKey: 'transit_route_simpang_4_kubang_gajah',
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
    nameKey: 'transit_route_simpang_4_kangar_jaya',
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
    nameKey: 'transit_route_kangar_jaya_wangulu',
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
    nameKey: 'transit_route_kangar_jaya_uniciti',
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
    nameKey: 'transit_route_kangar_jaya_simpang_4',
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
    nameKey: 'transit_route_cmart_pauh_putra',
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
