// ignore_for_file: deprecated_member_use
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_ms.dart';
import 'app_localizations_ta.dart';
import 'app_localizations_zh.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('ms'),
    Locale('ta'),
    Locale('zh'),
    Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant'),
  ];

  /// Localized label for nav map.
  ///
  /// In en, this message translates to:
  /// **'Campus Map'**
  String get nav_map;

  /// Localized label for nav transit.
  ///
  /// In en, this message translates to:
  /// **'Transit'**
  String get nav_transit;

  /// Localized label for nav hub.
  ///
  /// In en, this message translates to:
  /// **'Student Hub'**
  String get nav_hub;

  /// Localized label for nav settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get nav_settings;

  /// Localized label for consent title.
  ///
  /// In en, this message translates to:
  /// **'Before you get started'**
  String get consent_title;

  /// Localized label for consent body.
  ///
  /// In en, this message translates to:
  /// **'{appName} is an independent, unofficial companion app for UniMAP students. We are not affiliated with or endorsed by the university.'**
  String consent_body(String appName);

  /// Localized label for consent tos.
  ///
  /// In en, this message translates to:
  /// **'Terms of Service'**
  String get consent_tos;

  /// Localized label for consent privacy.
  ///
  /// In en, this message translates to:
  /// **'Privacy Policy'**
  String get consent_privacy;

  /// Localized label for consent checkbox.
  ///
  /// In en, this message translates to:
  /// **'I have read and agree to the Terms of Service and Privacy Policy.'**
  String get consent_checkbox;

  /// Localized label for consent agree.
  ///
  /// In en, this message translates to:
  /// **'Agree & Continue'**
  String get consent_agree;

  /// Localized label for consent docs english note.
  ///
  /// In en, this message translates to:
  /// **'Please note: The official legal documents are provided in English.'**
  String get consent_docs_english_note;

  /// Localized label for consent err save.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t save your choice. Please try again.'**
  String get consent_err_save;

  /// Localized label for campus pauh putra.
  ///
  /// In en, this message translates to:
  /// **'Pauh Putra'**
  String get campus_pauh_putra;

  /// Localized label for campus unicity.
  ///
  /// In en, this message translates to:
  /// **'Uniciti Alam'**
  String get campus_unicity;

  /// Localized label for campus kangar.
  ///
  /// In en, this message translates to:
  /// **'Kangar City'**
  String get campus_kangar;

  /// Localized label for campus simpang empat.
  ///
  /// In en, this message translates to:
  /// **'Simpang Empat'**
  String get campus_simpang_empat;

  /// Localized label for campus others.
  ///
  /// In en, this message translates to:
  /// **'Others'**
  String get campus_others;

  /// Localized label for place bus terminal pauh.
  ///
  /// In en, this message translates to:
  /// **'Central Bus Station (PFI)'**
  String get place_bus_terminal_pauh;

  /// Localized label for place pfi 1.
  ///
  /// In en, this message translates to:
  /// **'Tunku Abdul Rahman Residential College (PFI 1 / KKTAR)'**
  String get place_pfi_1;

  /// Localized label for place pfi 2.
  ///
  /// In en, this message translates to:
  /// **'Tuanku Tengku Fauziah Residential College (PFI 2 / KKTTF)'**
  String get place_pfi_2;

  /// Localized label for place irc.
  ///
  /// In en, this message translates to:
  /// **'International Residential College (IRC)'**
  String get place_irc;

  /// Localized label for place dk.
  ///
  /// In en, this message translates to:
  /// **'Lecture Hall (DK)'**
  String get place_dk;

  /// Localized label for place dewan ilmu.
  ///
  /// In en, this message translates to:
  /// **'Dewan Ilmu'**
  String get place_dewan_ilmu;

  /// Localized label for place ptsfp.
  ///
  /// In en, this message translates to:
  /// **'Tuanku Syed Faizuddin Putra Library (PTSFP)'**
  String get place_ptsfp;

  /// Localized label for place canselori.
  ///
  /// In en, this message translates to:
  /// **'Canselori'**
  String get place_canselori;

  /// Localized label for place dewan tuanku canselor.
  ///
  /// In en, this message translates to:
  /// **'Dewan Tuanku Canselor'**
  String get place_dewan_tuanku_canselor;

  /// Localized label for place student affairs.
  ///
  /// In en, this message translates to:
  /// **'Student Affairs & Alumni Department (HEPA)'**
  String get place_student_affairs;

  /// Localized label for place bumita.
  ///
  /// In en, this message translates to:
  /// **'Pauh Putra Residential College (Bumita)'**
  String get place_bumita;

  /// Localized label for place cafeteria pfi 2.
  ///
  /// In en, this message translates to:
  /// **'Cafeteria PFI 2'**
  String get place_cafeteria_pfi_2;

  /// Localized label for place fkc.
  ///
  /// In en, this message translates to:
  /// **'Faculty of Intelligent Computing (FKC)'**
  String get place_fkc;

  /// Localized label for place imk.
  ///
  /// In en, this message translates to:
  /// **'Institute of Engineering Mathematics (IMK)'**
  String get place_imk;

  /// Localized label for place fkten.
  ///
  /// In en, this message translates to:
  /// **'Faculty of Electronic Engineering & Technology (FKTEN)'**
  String get place_fkten;

  /// Localized label for place fkte.
  ///
  /// In en, this message translates to:
  /// **'Faculty of Electrical Engineering & Technology (FKTE)'**
  String get place_fkte;

  /// Localized label for place fktm.
  ///
  /// In en, this message translates to:
  /// **'Faculty of Mechanical Engineering & Technology (FKTM)'**
  String get place_fktm;

  /// Localized label for place pku.
  ///
  /// In en, this message translates to:
  /// **'University Health Centre (PKU)'**
  String get place_pku;

  /// Localized label for place tasik alumni.
  ///
  /// In en, this message translates to:
  /// **'Alumni Lake'**
  String get place_tasik_alumni;

  /// Localized label for place pasar pauh.
  ///
  /// In en, this message translates to:
  /// **'Pauh Putra Market'**
  String get place_pasar_pauh;

  /// Localized label for place human dev center.
  ///
  /// In en, this message translates to:
  /// **'Islamic and Human Development Centre'**
  String get place_human_dev_center;

  /// Localized label for place fktm fkte.
  ///
  /// In en, this message translates to:
  /// **'FKTM / FKTE'**
  String get place_fktm_fkte;

  /// Localized label for place kwsp admin.
  ///
  /// In en, this message translates to:
  /// **'KWSP Administration'**
  String get place_kwsp_admin;

  /// Localized label for place pusat koko.
  ///
  /// In en, this message translates to:
  /// **'Co-curricular Centre'**
  String get place_pusat_koko;

  /// Localized label for place dewan kg.
  ///
  /// In en, this message translates to:
  /// **'Kubang Gajah Multipurpose Hall'**
  String get place_dewan_kg;

  /// Localized label for place paintball park.
  ///
  /// In en, this message translates to:
  /// **'Paintball Park'**
  String get place_paintball_park;

  /// Localized label for place markas palapes.
  ///
  /// In en, this message translates to:
  /// **'Palapes Headquarters (ROTU)'**
  String get place_markas_palapes;

  /// Localized label for place seriab admin.
  ///
  /// In en, this message translates to:
  /// **'Seriab Administration'**
  String get place_seriab_admin;

  /// Localized label for place kptag.
  ///
  /// In en, this message translates to:
  /// **'Tan Sri Aishah Ghani Residential College (KKG / KPTAG)'**
  String get place_kptag;

  /// Localized label for place fktk.
  ///
  /// In en, this message translates to:
  /// **'Faculty of Chemical Engineering and Technology (FKTK)'**
  String get place_fktk;

  /// Localized label for place fkta.
  ///
  /// In en, this message translates to:
  /// **'Faculty of Civil Engineering and Technology (FKTA)'**
  String get place_fkta;

  /// Localized label for place kppj 1.
  ///
  /// In en, this message translates to:
  /// **'Jejawi Learning Complex 1 (KPPJ 1 / IKOM)'**
  String get place_kppj_1;

  /// Localized label for place kppj 2.
  ///
  /// In en, this message translates to:
  /// **'Jejawi Learning Complex 2 (KPPJ 2 / Muhibbah)'**
  String get place_kppj_2;

  /// Localized label for place kppj 3.
  ///
  /// In en, this message translates to:
  /// **'Jejawi Learning Complex 3 (KPPJ 3 / Dragon)'**
  String get place_kppj_3;

  /// Localized label for place pssk.
  ///
  /// In en, this message translates to:
  /// **'Social Sciences and Humanities Library (PSSK)'**
  String get place_pssk;

  /// Localized label for place ikdm.
  ///
  /// In en, this message translates to:
  /// **'IKOM / Kubang Gajah / Dragon / Muhibbah'**
  String get place_ikdm;

  /// Localized label for place dragon muhibbah.
  ///
  /// In en, this message translates to:
  /// **'Dragon / Muhibbah (KPPJ 3 / KPPJ 2)'**
  String get place_dragon_muhibbah;

  /// Localized label for place unicity fitness.
  ///
  /// In en, this message translates to:
  /// **'Unicity Fitness'**
  String get place_unicity_fitness;

  /// Localized label for place kpua.
  ///
  /// In en, this message translates to:
  /// **'Uniciti Alam Residential College (KPUA)'**
  String get place_kpua;

  /// Localized label for place INSAT.
  ///
  /// In en, this message translates to:
  /// **'Institute of Sustainable Agrotechnology (INSAT)'**
  String get place_INSAT;

  /// Localized label for place fpk.
  ///
  /// In en, this message translates to:
  /// **'Faculty of Business and Communication (FPK)'**
  String get place_fpk;

  /// Localized label for place kptaab.
  ///
  /// In en, this message translates to:
  /// **'Tun Abdullah Ahmad Badawi Residential College (KKI / KPTAAB)'**
  String get place_kptaab;

  /// Localized label for place bus terminal simpang4.
  ///
  /// In en, this message translates to:
  /// **'Simpang Empat Bus Station'**
  String get place_bus_terminal_simpang4;

  /// Localized label for place cmart.
  ///
  /// In en, this message translates to:
  /// **'C-Mart (Arau)'**
  String get place_cmart;

  /// Localized label for place kangar jaya.
  ///
  /// In en, this message translates to:
  /// **'Kangar Jaya'**
  String get place_kangar_jaya;

  /// Localized label for place pusat sukan.
  ///
  /// In en, this message translates to:
  /// **'Sports Centre (Pusat Sukan)'**
  String get place_pusat_sukan;

  /// Localized label for map switch campus.
  ///
  /// In en, this message translates to:
  /// **'Switch campus'**
  String get map_switch_campus;

  /// Localized label for map center on me.
  ///
  /// In en, this message translates to:
  /// **'Center on my location'**
  String get map_center_on_me;

  /// Localized label for map follow heading.
  ///
  /// In en, this message translates to:
  /// **'Follow my heading'**
  String get map_follow_heading;

  /// Localized label for map follow location.
  ///
  /// In en, this message translates to:
  /// **'Follow my location'**
  String get map_follow_location;

  /// Localized label for map stop following.
  ///
  /// In en, this message translates to:
  /// **'Stop following'**
  String get map_stop_following;

  /// Localized label for map announce centered.
  ///
  /// In en, this message translates to:
  /// **'Centered on your location.'**
  String get map_announce_centered;

  /// Localized label for map announce following heading.
  ///
  /// In en, this message translates to:
  /// **'Following your heading. The map turns as you turn.'**
  String get map_announce_following_heading;

  /// Localized label for map announce following location.
  ///
  /// In en, this message translates to:
  /// **'Following your location.'**
  String get map_announce_following_location;

  /// Localized label for map announce follow stopped.
  ///
  /// In en, this message translates to:
  /// **'Stopped following.'**
  String get map_announce_follow_stopped;

  /// Localized label for map err follow failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t follow your location. Check that location is on, then try again.'**
  String get map_err_follow_failed;

  /// Localized label for map err follow service off.
  ///
  /// In en, this message translates to:
  /// **'Location was turned off, so following stopped.'**
  String get map_err_follow_service_off;

  /// Localized label for settings map view header.
  ///
  /// In en, this message translates to:
  /// **'Map view'**
  String get settings_map_view_header;

  /// Localized label for settings map view 2d.
  ///
  /// In en, this message translates to:
  /// **'2D'**
  String get settings_map_view_2d;

  /// Localized label for settings map view 3d.
  ///
  /// In en, this message translates to:
  /// **'3D'**
  String get settings_map_view_3d;

  /// Localized label for settings map view 2d desc.
  ///
  /// In en, this message translates to:
  /// **'Flat map, no tilt'**
  String get settings_map_view_2d_desc;

  /// Localized label for settings map view 3d desc.
  ///
  /// In en, this message translates to:
  /// **'Tilted map with 3D buildings'**
  String get settings_map_view_3d_desc;

  /// Localized label for map search hint.
  ///
  /// In en, this message translates to:
  /// **'Search places...'**
  String get map_search_hint;

  /// Localized label for map dialog open in maps.
  ///
  /// In en, this message translates to:
  /// **'Open in Maps'**
  String get map_dialog_open_in_maps;

  /// Localized label for map err enable location.
  ///
  /// In en, this message translates to:
  /// **'Please enable location services to use this feature.'**
  String get map_err_enable_location;

  /// Localized label for map err permission denied.
  ///
  /// In en, this message translates to:
  /// **'Location permission denied.'**
  String get map_err_permission_denied;

  /// Localized label for map err permission denied forever.
  ///
  /// In en, this message translates to:
  /// **'Location access is turned off for this app. You can enable it in your device Settings.'**
  String get map_err_permission_denied_forever;

  /// Localized label for map action open settings.
  ///
  /// In en, this message translates to:
  /// **'Open Settings'**
  String get map_action_open_settings;

  /// Localized label for map err location timeout.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t pinpoint your location in time. Please try again.'**
  String get map_err_location_timeout;

  /// Localized label for map err get location.
  ///
  /// In en, this message translates to:
  /// **'Unable to find your current location. Please try again.'**
  String get map_err_get_location;

  /// Localized label for map err outside bounds.
  ///
  /// In en, this message translates to:
  /// **'Looks like you\'re outside the campus map area, so we\'ve centered the map on your selected campus instead.'**
  String get map_err_outside_bounds;

  /// Localized label for map nearby announcement.
  ///
  /// In en, this message translates to:
  /// **'Centered on your location. Nearby: {list}.'**
  String map_nearby_announcement(String list);

  /// Localized label for map nearby announcement empty.
  ///
  /// In en, this message translates to:
  /// **'Centered on your location. No points of interest nearby.'**
  String get map_nearby_announcement_empty;

  /// Localized label for map err open maps.
  ///
  /// In en, this message translates to:
  /// **'Could not open the maps app.'**
  String get map_err_open_maps;

  /// Localized label for map err open maps detail.
  ///
  /// In en, this message translates to:
  /// **'Could not open the maps app.'**
  String get map_err_open_maps_detail;

  /// Localized label for map err load failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load the map. Check your connection and try again.'**
  String get map_err_load_failed;

  /// Localized label for map action retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get map_action_retry;

  /// Localized label for map search no results.
  ///
  /// In en, this message translates to:
  /// **'No matching locations found'**
  String get map_search_no_results;

  /// Localized label for map search clear.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get map_search_clear;

  /// Localized label for common dismiss.
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get common_dismiss;

  /// Localized label for map search current suffix.
  ///
  /// In en, this message translates to:
  /// **'(Current)'**
  String get map_search_current_suffix;

  /// Localized label for map search result one.
  ///
  /// In en, this message translates to:
  /// **'1 result'**
  String get map_search_result_one;

  /// Localized label for map search results count.
  ///
  /// In en, this message translates to:
  /// **'{count} results'**
  String map_search_results_count(String count);

  /// Localized label for transit title.
  ///
  /// In en, this message translates to:
  /// **'Transit Tracker'**
  String get transit_title;

  /// Localized label for transit notice main.
  ///
  /// In en, this message translates to:
  /// **'Bus times follow the operators\' schedule and are not live bus tracking, so they may change. Try to arrive at your bus stop about 15 minutes early.'**
  String get transit_notice_main;

  /// Localized label for transit notice friday on.
  ///
  /// In en, this message translates to:
  /// **'Service is paused from {break_time} for Friday prayers.'**
  String transit_notice_friday_on(String break_time);

  /// Localized label for transit route a.
  ///
  /// In en, this message translates to:
  /// **'Route A'**
  String get transit_route_a;

  /// Localized label for transit route b.
  ///
  /// In en, this message translates to:
  /// **'Route B'**
  String get transit_route_b;

  /// Localized label for transit route c.
  ///
  /// In en, this message translates to:
  /// **'Route IRC: IRC → Campus Alam Zone'**
  String get transit_route_c;

  /// Localized label for transit route c return.
  ///
  /// In en, this message translates to:
  /// **'Route IRC: Campus Alam Zone → IRC'**
  String get transit_route_c_return;

  /// Localized label for transit route pauh putra wangulu.
  ///
  /// In en, this message translates to:
  /// **'Pauh Putra → Wang Ulu'**
  String get transit_route_pauh_putra_wangulu;

  /// Localized label for transit route pauh putra simpang 4.
  ///
  /// In en, this message translates to:
  /// **'Pauh Putra → Simpang Empat'**
  String get transit_route_pauh_putra_simpang_4;

  /// Localized label for transit route pauh putra uniciti.
  ///
  /// In en, this message translates to:
  /// **'Pauh Putra → Uniciti Alam'**
  String get transit_route_pauh_putra_uniciti;

  /// Localized label for transit route pauh putra cmart.
  ///
  /// In en, this message translates to:
  /// **'Pauh Putra → C-Mart Arau'**
  String get transit_route_pauh_putra_cmart;

  /// Localized label for transit route irc pusat sukan.
  ///
  /// In en, this message translates to:
  /// **'IRC / Bumita → Pusat Sukan'**
  String get transit_route_irc_pusat_sukan;

  /// Localized label for transit route pusat sukan irc.
  ///
  /// In en, this message translates to:
  /// **'Pusat Sukan → IRC / Bumita'**
  String get transit_route_pusat_sukan_irc;

  /// Localized label for transit route pfi pusat sukan.
  ///
  /// In en, this message translates to:
  /// **'PFI 1 / PFI 2 → Pusat Sukan'**
  String get transit_route_pfi_pusat_sukan;

  /// Localized label for transit route pusat sukan pfi.
  ///
  /// In en, this message translates to:
  /// **'Pusat Sukan → PFI 1 / PFI 2'**
  String get transit_route_pusat_sukan_pfi;

  /// Localized label for transit route wangulu pauh putra.
  ///
  /// In en, this message translates to:
  /// **'Wang Ulu → Pauh Putra'**
  String get transit_route_wangulu_pauh_putra;

  /// Localized label for transit route wangulu kubang gajah.
  ///
  /// In en, this message translates to:
  /// **'Wang Ulu → Kubang Gajah'**
  String get transit_route_wangulu_kubang_gajah;

  /// Localized label for transit route kubang gajah wangulu.
  ///
  /// In en, this message translates to:
  /// **'Kubang Gajah → Wang Ulu'**
  String get transit_route_kubang_gajah_wangulu;

  /// Localized label for transit route wangulu kangar jaya.
  ///
  /// In en, this message translates to:
  /// **'Wang Ulu → Kangar Jaya'**
  String get transit_route_wangulu_kangar_jaya;

  /// Localized label for transit route ikom uniciti.
  ///
  /// In en, this message translates to:
  /// **'IKOM Jejawi → Uniciti Alam'**
  String get transit_route_ikom_uniciti;

  /// Localized label for transit route kubang gajah simpang 4.
  ///
  /// In en, this message translates to:
  /// **'Kubang Gajah → Simpang Empat'**
  String get transit_route_kubang_gajah_simpang_4;

  /// Localized label for transit route uniciti pauh putra.
  ///
  /// In en, this message translates to:
  /// **'Uniciti Alam → Pauh Putra'**
  String get transit_route_uniciti_pauh_putra;

  /// Localized label for transit route uniciti ikom.
  ///
  /// In en, this message translates to:
  /// **'Uniciti Alam → IKOM Jejawi'**
  String get transit_route_uniciti_ikom;

  /// Localized label for transit route uniciti kangar jaya.
  ///
  /// In en, this message translates to:
  /// **'Uniciti Alam → Kangar Jaya'**
  String get transit_route_uniciti_kangar_jaya;

  /// Localized label for transit route simpang 4 pauh putra.
  ///
  /// In en, this message translates to:
  /// **'Simpang Empat → Pauh Putra'**
  String get transit_route_simpang_4_pauh_putra;

  /// Localized label for transit route simpang 4 kubang gajah.
  ///
  /// In en, this message translates to:
  /// **'Simpang Empat → Kubang Gajah'**
  String get transit_route_simpang_4_kubang_gajah;

  /// Localized label for transit route simpang 4 kangar jaya.
  ///
  /// In en, this message translates to:
  /// **'Simpang Empat → Kangar Jaya'**
  String get transit_route_simpang_4_kangar_jaya;

  /// Localized label for transit route kangar jaya wangulu.
  ///
  /// In en, this message translates to:
  /// **'Kangar Jaya → Wang Ulu'**
  String get transit_route_kangar_jaya_wangulu;

  /// Localized label for transit route kangar jaya uniciti.
  ///
  /// In en, this message translates to:
  /// **'Kangar Jaya → Uniciti Alam'**
  String get transit_route_kangar_jaya_uniciti;

  /// Localized label for transit route kangar jaya simpang 4.
  ///
  /// In en, this message translates to:
  /// **'Kangar Jaya → Simpang Empat'**
  String get transit_route_kangar_jaya_simpang_4;

  /// Localized label for transit route cmart pauh putra.
  ///
  /// In en, this message translates to:
  /// **'C-Mart Arau → Pauh Putra'**
  String get transit_route_cmart_pauh_putra;

  /// Localized label for transit no services.
  ///
  /// In en, this message translates to:
  /// **'No buses are running on this route today.'**
  String get transit_no_services;

  /// Localized label for transit service starts.
  ///
  /// In en, this message translates to:
  /// **'Buses start running at {time} today.'**
  String transit_service_starts(String time);

  /// Localized label for transit service ended.
  ///
  /// In en, this message translates to:
  /// **'Bus service has ended for today. The last bus departed at {time}.'**
  String transit_service_ended(String time);

  /// Localized label for transit current bus.
  ///
  /// In en, this message translates to:
  /// **'Current Bus'**
  String get transit_current_bus;

  /// Localized label for transit next bus.
  ///
  /// In en, this message translates to:
  /// **'Next Bus'**
  String get transit_next_bus;

  /// Localized label for widget following bus.
  ///
  /// In en, this message translates to:
  /// **'Following Bus'**
  String get widget_following_bus;

  /// Localized label for widget next stop.
  ///
  /// In en, this message translates to:
  /// **'Next Stop'**
  String get widget_next_stop;

  /// Localized label for widget departing from.
  ///
  /// In en, this message translates to:
  /// **'Departing'**
  String get widget_departing_from;

  /// Localized label for transit departs in.
  ///
  /// In en, this message translates to:
  /// **'Departs in {min} min'**
  String transit_departs_in(String min);

  /// Localized label for transit route completed.
  ///
  /// In en, this message translates to:
  /// **'Service Ended'**
  String get transit_route_completed;

  /// Localized label for transit route sequence.
  ///
  /// In en, this message translates to:
  /// **'Route Sequence'**
  String get transit_route_sequence;

  /// Localized label for transit departure point.
  ///
  /// In en, this message translates to:
  /// **'Departure Point'**
  String get transit_departure_point;

  /// Localized label for transit final stop.
  ///
  /// In en, this message translates to:
  /// **'Final Stop'**
  String get transit_final_stop;

  /// Localized label for transit stop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get transit_stop;

  /// Localized label for transit stop map confirm title.
  ///
  /// In en, this message translates to:
  /// **'View on map?'**
  String get transit_stop_map_confirm_title;

  /// Localized label for transit stop map confirm body.
  ///
  /// In en, this message translates to:
  /// **'Jump to {stop} on the campus map?'**
  String transit_stop_map_confirm_body(String stop);

  /// Localized label for transit stop map confirm action.
  ///
  /// In en, this message translates to:
  /// **'View on Map'**
  String get transit_stop_map_confirm_action;

  /// Localized label for transit stop no pin.
  ///
  /// In en, this message translates to:
  /// **'{stop} hasn\'t been pinned yet, so we can\'t show it on the map right now.'**
  String transit_stop_no_pin(String stop);

  /// Localized label for transit stop pick destination title.
  ///
  /// In en, this message translates to:
  /// **'Choose a destination'**
  String get transit_stop_pick_destination_title;

  /// Localized label for transit stop pick destination body.
  ///
  /// In en, this message translates to:
  /// **'{stop} covers a few different spots. Where would you like to go?'**
  String transit_stop_pick_destination_body(String stop);

  /// Localized label for action cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get action_cancel;

  /// Localized label for transit swap direction.
  ///
  /// In en, this message translates to:
  /// **'Swap'**
  String get transit_swap_direction;

  /// Localized label for widget pin button.
  ///
  /// In en, this message translates to:
  /// **'Pin to Home Screen'**
  String get widget_pin_button;

  /// Localized label for widget unpin button.
  ///
  /// In en, this message translates to:
  /// **'Unpin route'**
  String get widget_unpin_button;

  /// Localized label for widget pin button short.
  ///
  /// In en, this message translates to:
  /// **'Widget'**
  String get widget_pin_button_short;

  /// Localized label for widget unpin button short.
  ///
  /// In en, this message translates to:
  /// **'Unpin'**
  String get widget_unpin_button_short;

  /// Localized label for widget pin awaiting button short.
  ///
  /// In en, this message translates to:
  /// **'Confirming…'**
  String get widget_pin_awaiting_button_short;

  /// Localized label for widget pin awaiting semantic label.
  ///
  /// In en, this message translates to:
  /// **'Confirming whether the widget was added to your Home Screen'**
  String get widget_pin_awaiting_semantic_label;

  /// Localized label for widget pin confirm snackbar.
  ///
  /// In en, this message translates to:
  /// **'{route} pinned to your Home Screen'**
  String widget_pin_confirm_snackbar(String route);

  /// Localized label for widget pin manual snackbar.
  ///
  /// In en, this message translates to:
  /// **'{route} will show once you add the widget from your Home Screen\'s widget picker'**
  String widget_pin_manual_snackbar(String route);

  /// Localized label for widget unpin confirm snackbar.
  ///
  /// In en, this message translates to:
  /// **'Removed from your Home Screen'**
  String get widget_unpin_confirm_snackbar;

  /// Localized label for widget updated at label.
  ///
  /// In en, this message translates to:
  /// **'Updated {time}'**
  String widget_updated_at_label(String time);

  /// Localized label for widget empty title.
  ///
  /// In en, this message translates to:
  /// **'No route pinned'**
  String get widget_empty_title;

  /// Localized label for widget empty body.
  ///
  /// In en, this message translates to:
  /// **'Open The Blue Pocket and pin a bus route to see it here.'**
  String get widget_empty_body;

  /// Localized label for widget open action.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get widget_open_action;

  /// Localized label for widget refresh action.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get widget_refresh_action;

  /// Localized label for widget badge paused.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get widget_badge_paused;

  /// Localized label for widget badge ended.
  ///
  /// In en, this message translates to:
  /// **'Ended'**
  String get widget_badge_ended;

  /// Localized label for widget badge no service.
  ///
  /// In en, this message translates to:
  /// **'No service'**
  String get widget_badge_no_service;

  /// Localized label for widget now short.
  ///
  /// In en, this message translates to:
  /// **'Now'**
  String get widget_now_short;

  /// Localized label for widget stale suffix.
  ///
  /// In en, this message translates to:
  /// **' · May be outdated'**
  String get widget_stale_suffix;

  /// Localized label for widget duration minutes.
  ///
  /// In en, this message translates to:
  /// **'{min} min'**
  String widget_duration_minutes(String min);

  /// Localized label for widget duration hours.
  ///
  /// In en, this message translates to:
  /// **'{hr} hr'**
  String widget_duration_hours(String hr);

  /// Localized label for widget duration hours minutes.
  ///
  /// In en, this message translates to:
  /// **'{hr} hr {min} min'**
  String widget_duration_hours_minutes(String hr, String min);

  /// Localized label for widget arrive eta now.
  ///
  /// In en, this message translates to:
  /// **'{time} · Arriving now'**
  String widget_arrive_eta_now(String time);

  /// Localized label for widget arrive eta in.
  ///
  /// In en, this message translates to:
  /// **'{time} · Arriving in {duration}'**
  String widget_arrive_eta_in(String time, String duration);

  /// Localized label for widget depart eta now.
  ///
  /// In en, this message translates to:
  /// **'{time} · Departing now'**
  String widget_depart_eta_now(String time);

  /// Localized label for widget depart eta in.
  ///
  /// In en, this message translates to:
  /// **'{time} · Departing in {duration}'**
  String widget_depart_eta_in(String time, String duration);

  /// Localized label for hub title.
  ///
  /// In en, this message translates to:
  /// **'Student Hub'**
  String get hub_title;

  /// Localized label for hub secure note.
  ///
  /// In en, this message translates to:
  /// **'Opens securely within the app. Your login details are handled between you and UniMAP.'**
  String get hub_secure_note;

  /// Localized label for hub section academic.
  ///
  /// In en, this message translates to:
  /// **'Academic & Utilities'**
  String get hub_section_academic;

  /// Localized label for hub section social.
  ///
  /// In en, this message translates to:
  /// **'Official Social Media'**
  String get hub_section_social;

  /// Localized label for hub section emergency.
  ///
  /// In en, this message translates to:
  /// **'Emergency Contacts'**
  String get hub_section_emergency;

  /// Localized label for hub link urlearn title.
  ///
  /// In en, this message translates to:
  /// **'URLearn'**
  String get hub_link_urlearn_title;

  /// Localized label for hub link urlearn subtitle.
  ///
  /// In en, this message translates to:
  /// **'UniMAP URLearn / LMS Portal'**
  String get hub_link_urlearn_subtitle;

  /// Localized label for hub link osi title.
  ///
  /// In en, this message translates to:
  /// **'OSI Portal'**
  String get hub_link_osi_title;

  /// Localized label for hub link osi subtitle.
  ///
  /// In en, this message translates to:
  /// **'Online Student Information System'**
  String get hub_link_osi_subtitle;

  /// Localized label for hub link course reg title.
  ///
  /// In en, this message translates to:
  /// **'Course Registration'**
  String get hub_link_course_reg_title;

  /// Localized label for hub link course reg subtitle.
  ///
  /// In en, this message translates to:
  /// **'Course registration for students'**
  String get hub_link_course_reg_subtitle;

  /// Localized label for hub link course prereg title.
  ///
  /// In en, this message translates to:
  /// **'Course Pre-Registration'**
  String get hub_link_course_prereg_title;

  /// Localized label for hub link course prereg subtitle.
  ///
  /// In en, this message translates to:
  /// **'Course pre-registration for students'**
  String get hub_link_course_prereg_subtitle;

  /// Localized label for hub link website title.
  ///
  /// In en, this message translates to:
  /// **'Official Website'**
  String get hub_link_website_title;

  /// Localized label for hub link website subtitle.
  ///
  /// In en, this message translates to:
  /// **'News, events, and campus info'**
  String get hub_link_website_subtitle;

  /// Localized label for hub link calendar title.
  ///
  /// In en, this message translates to:
  /// **'Academic Calendar'**
  String get hub_link_calendar_title;

  /// Localized label for hub link calendar subtitle.
  ///
  /// In en, this message translates to:
  /// **'Important Academic Dates and Schedules'**
  String get hub_link_calendar_subtitle;

  /// Localized label for hub link complaint title.
  ///
  /// In en, this message translates to:
  /// **'Complaints'**
  String get hub_link_complaint_title;

  /// Localized label for hub link complaint subtitle.
  ///
  /// In en, this message translates to:
  /// **'Submit your complaints and suggestions'**
  String get hub_link_complaint_subtitle;

  /// Localized label for hub link library title.
  ///
  /// In en, this message translates to:
  /// **'Library Catalog'**
  String get hub_link_library_title;

  /// Localized label for hub link library subtitle.
  ///
  /// In en, this message translates to:
  /// **'Check and manage your library account'**
  String get hub_link_library_subtitle;

  /// Localized label for hub link eaduan title.
  ///
  /// In en, this message translates to:
  /// **'e-Aduan (Hostel)'**
  String get hub_link_eaduan_title;

  /// Localized label for hub link eaduan subtitle.
  ///
  /// In en, this message translates to:
  /// **'Report damage in your residential college'**
  String get hub_link_eaduan_subtitle;

  /// Localized label for hub link urpay title.
  ///
  /// In en, this message translates to:
  /// **'URPay'**
  String get hub_link_urpay_title;

  /// Localized label for hub link urpay subtitle.
  ///
  /// In en, this message translates to:
  /// **'UniMAP\'s cashless payment portal'**
  String get hub_link_urpay_subtitle;

  /// Localized label for hub link national title.
  ///
  /// In en, this message translates to:
  /// **'National Emergency (999)'**
  String get hub_link_national_title;

  /// Localized label for hub link national subtitle.
  ///
  /// In en, this message translates to:
  /// **'Ambulance, Police, and Fire & Rescue'**
  String get hub_link_national_subtitle;

  /// Localized label for hub link security title.
  ///
  /// In en, this message translates to:
  /// **'UniMAP Security (Bilik Gerakan)'**
  String get hub_link_security_title;

  /// Localized label for hub link security subtitle.
  ///
  /// In en, this message translates to:
  /// **'Primary 24/7 campus security line'**
  String get hub_link_security_subtitle;

  /// Localized label for hub link health title.
  ///
  /// In en, this message translates to:
  /// **'UniMAP Health Centre (PKU)'**
  String get hub_link_health_title;

  /// Localized label for hub link health subtitle.
  ///
  /// In en, this message translates to:
  /// **'Campus emergency medical response'**
  String get hub_link_health_subtitle;

  /// Localized label for hub link htf title.
  ///
  /// In en, this message translates to:
  /// **'Hospital Tuanku Fauziah (HTF)'**
  String get hub_link_htf_title;

  /// Localized label for hub link htf subtitle.
  ///
  /// In en, this message translates to:
  /// **'Main public hospital in Perlis'**
  String get hub_link_htf_subtitle;

  /// Localized label for hub err open.
  ///
  /// In en, this message translates to:
  /// **'Could not open {title}.'**
  String hub_err_open(String title);

  /// Localized label for hub shortcut add.
  ///
  /// In en, this message translates to:
  /// **'Add {title} to Home Screen'**
  String hub_shortcut_add(String title);

  /// Localized label for hub shortcut added state.
  ///
  /// In en, this message translates to:
  /// **'{title} is on your Home Screen'**
  String hub_shortcut_added_state(String title);

  /// Localized label for hub shortcut awaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting for your confirmation…'**
  String get hub_shortcut_awaiting;

  /// Localized label for hub shortcut added snackbar.
  ///
  /// In en, this message translates to:
  /// **'{title} added to your Home Screen'**
  String hub_shortcut_added_snackbar(String title);

  /// Localized label for hub shortcut already snackbar.
  ///
  /// In en, this message translates to:
  /// **'{title} is already on your Home Screen. Press and hold its icon there to remove it.'**
  String hub_shortcut_already_snackbar(String title);

  /// Localized label for hub shortcut failed snackbar.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t add the shortcut. Your launcher may not support it.'**
  String get hub_shortcut_failed_snackbar;

  /// Localized label for hub shortcut disabled message.
  ///
  /// In en, this message translates to:
  /// **'This shortcut is no longer available. Update The Blue Pocket to get it back.'**
  String get hub_shortcut_disabled_message;

  /// Localized label for settings widgets header.
  ///
  /// In en, this message translates to:
  /// **'Home Screen'**
  String get settings_widgets_header;

  /// Localized label for settings widgets row.
  ///
  /// In en, this message translates to:
  /// **'Widgets & Shortcuts'**
  String get settings_widgets_row;

  /// Localized label for ws title.
  ///
  /// In en, this message translates to:
  /// **'Widgets & Shortcuts'**
  String get ws_title;

  /// Localized label for ws bus header.
  ///
  /// In en, this message translates to:
  /// **'Bus Timetable Widget'**
  String get ws_bus_header;

  /// Localized label for ws bus route label.
  ///
  /// In en, this message translates to:
  /// **'Route'**
  String get ws_bus_route_label;

  /// Localized label for ws portals header.
  ///
  /// In en, this message translates to:
  /// **'Portal Shortcuts'**
  String get ws_portals_header;

  /// Localized label for ws portals unsupported.
  ///
  /// In en, this message translates to:
  /// **'Your launcher doesn\'t let apps add shortcuts. Press and hold The Blue Pocket icon and drag a portal from the menu onto your Home Screen instead.'**
  String get ws_portals_unsupported;

  /// Localized label for ws portal add.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get ws_portal_add;

  /// Localized label for ws portal added.
  ///
  /// In en, this message translates to:
  /// **'Added'**
  String get ws_portal_added;

  /// Localized label for ws quick header.
  ///
  /// In en, this message translates to:
  /// **'Quick Links Widget'**
  String get ws_quick_header;

  /// Localized label for ws quick links widget name.
  ///
  /// In en, this message translates to:
  /// **'Quick Links'**
  String get ws_quick_links_widget_name;

  /// Localized label for ws howto header.
  ///
  /// In en, this message translates to:
  /// **'How to add a widget'**
  String get ws_howto_header;

  /// Localized label for ws howto 1.
  ///
  /// In en, this message translates to:
  /// **'Press and hold an empty spot on your Home Screen.'**
  String get ws_howto_1;

  /// Localized label for ws howto 2.
  ///
  /// In en, this message translates to:
  /// **'Tap the + button in the top corner.'**
  String get ws_howto_2;

  /// Localized label for ws howto 3.
  ///
  /// In en, this message translates to:
  /// **'Search for \"The Blue Pocket\" and pick a widget.'**
  String get ws_howto_3;

  /// Localized label for ws howto 4.
  ///
  /// In en, this message translates to:
  /// **'Tap Add Widget, then Done.'**
  String get ws_howto_4;

  /// Localized label for settings hub links row.
  ///
  /// In en, this message translates to:
  /// **'Customize Hub Links'**
  String get settings_hub_links_row;

  /// Localized label for hubcustom title.
  ///
  /// In en, this message translates to:
  /// **'Customize Hub Links'**
  String get hubcustom_title;

  /// Localized label for hubcustom intro.
  ///
  /// In en, this message translates to:
  /// **'Choose which portals appear in the Student Hub, and in what order.'**
  String get hubcustom_intro;

  /// Localized label for hubcustom tip.
  ///
  /// In en, this message translates to:
  /// **'Press and hold a row to drag it, or use the arrow buttons.'**
  String get hubcustom_tip;

  /// Localized label for hubcustom min one.
  ///
  /// In en, this message translates to:
  /// **'At least one portal must stay visible.'**
  String get hubcustom_min_one;

  /// Localized label for hubcustom reset.
  ///
  /// In en, this message translates to:
  /// **'Reset to default'**
  String get hubcustom_reset;

  /// Localized label for hubcustom reset snackbar.
  ///
  /// In en, this message translates to:
  /// **'Hub links reset to default'**
  String get hubcustom_reset_snackbar;

  /// Localized label for hubcustom move up.
  ///
  /// In en, this message translates to:
  /// **'Move {title} up'**
  String hubcustom_move_up(String title);

  /// Localized label for hubcustom move down.
  ///
  /// In en, this message translates to:
  /// **'Move {title} down'**
  String hubcustom_move_down(String title);

  /// Localized label for hubcustom moved announcement.
  ///
  /// In en, this message translates to:
  /// **'{title} moved to position {position} of {total}'**
  String hubcustom_moved_announcement(
    String title,
    String position,
    String total,
  );

  /// Localized label for settings title.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings_title;

  /// Localized label for settings language header.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settings_language_header;

  /// Localized label for settings map filters header.
  ///
  /// In en, this message translates to:
  /// **'Map Filters'**
  String get settings_map_filters_header;

  /// Localized label for settings theme header.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get settings_theme_header;

  /// Localized label for theme system.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get theme_system;

  /// Localized label for theme light.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get theme_light;

  /// Localized label for theme dark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get theme_dark;

  /// Localized label for settings about header.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get settings_about_header;

  /// Localized label for settings about app.
  ///
  /// In en, this message translates to:
  /// **'About This App'**
  String get settings_about_app;

  /// Localized label for settings legal.
  ///
  /// In en, this message translates to:
  /// **'Legal & Privacy'**
  String get settings_legal;

  /// Localized label for about title.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get about_title;

  /// Localized label for about version label.
  ///
  /// In en, this message translates to:
  /// **'Version {version}'**
  String about_version_label(String version);

  /// Localized label for about tagline.
  ///
  /// In en, this message translates to:
  /// **'Your Campus Companion'**
  String get about_tagline;

  /// Localized label for about description.
  ///
  /// In en, this message translates to:
  /// **'The Blue Pocket brings campus maps, bus schedules, class timetables, and essential student services together in one place, making it easier for Universiti Malaysia Perlis (UniMAP) students to navigate campus life. No account or sign-up is needed, and there are no ads.'**
  String get about_description;

  /// Localized label for about features header.
  ///
  /// In en, this message translates to:
  /// **'Features'**
  String get about_features_header;

  /// Localized label for about feature maps title.
  ///
  /// In en, this message translates to:
  /// **'Campus Maps'**
  String get about_feature_maps_title;

  /// Localized label for about feature maps desc.
  ///
  /// In en, this message translates to:
  /// **'Explore interactive maps of UniMAP campuses to get a better sense of where buildings and facilities are located.'**
  String get about_feature_maps_desc;

  /// Localized label for about feature transit title.
  ///
  /// In en, this message translates to:
  /// **'Transit Schedules'**
  String get about_feature_transit_title;

  /// Localized label for about feature transit desc.
  ///
  /// In en, this message translates to:
  /// **'Check campus and hostel bus routes and departure times at a glance. Times follow the operators\' timetable and are not live tracking.'**
  String get about_feature_transit_desc;

  /// Localized label for about feature timetable title.
  ///
  /// In en, this message translates to:
  /// **'Timetable & Reminders'**
  String get about_feature_timetable_title;

  /// Localized label for about feature timetable desc.
  ///
  /// In en, this message translates to:
  /// **'View your group\'s class schedule, customise classes, get on-device reminders before class, and export or share your timetable.'**
  String get about_feature_timetable_desc;

  /// Localized label for about feature hub title.
  ///
  /// In en, this message translates to:
  /// **'Student Hub'**
  String get about_feature_hub_title;

  /// Localized label for about feature hub desc.
  ///
  /// In en, this message translates to:
  /// **'Access official UniMAP portals, the academic calendar, and support services without leaving the app.'**
  String get about_feature_hub_desc;

  /// Localized label for about feature emergency title.
  ///
  /// In en, this message translates to:
  /// **'Emergency Contacts'**
  String get about_feature_emergency_title;

  /// Localized label for about feature emergency desc.
  ///
  /// In en, this message translates to:
  /// **'Quickly reach campus security, health services, and national emergency lines when you need them.'**
  String get about_feature_emergency_desc;

  /// Localized label for about feedback label.
  ///
  /// In en, this message translates to:
  /// **'Send Feedback'**
  String get about_feedback_label;

  /// Localized label for about email launch failed.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t open your email app. Please reach out to us directly at {email}.'**
  String about_email_launch_failed(String email);

  /// Localized label for about feature widgets title.
  ///
  /// In en, this message translates to:
  /// **'Widgets & Shortcuts'**
  String get about_feature_widgets_title;

  /// Localized label for about feature widgets desc.
  ///
  /// In en, this message translates to:
  /// **'Pin your regular bus route to a home screen widget and, on Android, add one-tap shortcuts to the portals you use most.'**
  String get about_feature_widgets_desc;

  /// Localized label for about independent note.
  ///
  /// In en, this message translates to:
  /// **'The Blue Pocket is an independent, student-developed app. It is not affiliated with, endorsed by, or an official application of UniMAP.'**
  String get about_independent_note;

  /// Localized label for legal licenses.
  ///
  /// In en, this message translates to:
  /// **'Open-Source Licenses'**
  String get legal_licenses;

  /// Localized label for legal licenses other.
  ///
  /// In en, this message translates to:
  /// **'Other notices'**
  String get legal_licenses_other;

  /// Localized label for about email copy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get about_email_copy;

  /// Localized label for about email copied.
  ///
  /// In en, this message translates to:
  /// **'Email address copied'**
  String get about_email_copied;

  /// Localized label for about version copied.
  ///
  /// In en, this message translates to:
  /// **'Version copied'**
  String get about_version_copied;

  /// Localized label for legal title.
  ///
  /// In en, this message translates to:
  /// **'Legal & Terms'**
  String get legal_title;

  /// Localized label for legal hub intro.
  ///
  /// In en, this message translates to:
  /// **'Review our Privacy Policy and Terms of Service to understand how we protect your data and the terms that apply to your use of the app.'**
  String get legal_hub_intro;

  /// Localized label for legal privacy policy.
  ///
  /// In en, this message translates to:
  /// **'Privacy Policy'**
  String get legal_privacy_policy;

  /// Localized label for legal terms.
  ///
  /// In en, this message translates to:
  /// **'Terms of Service'**
  String get legal_terms;

  /// Localized label for poi category academic.
  ///
  /// In en, this message translates to:
  /// **'Academic'**
  String get poi_category_academic;

  /// Localized label for poi category services.
  ///
  /// In en, this message translates to:
  /// **'Services'**
  String get poi_category_services;

  /// Localized label for poi category food.
  ///
  /// In en, this message translates to:
  /// **'Food'**
  String get poi_category_food;

  /// Localized label for poi category residential.
  ///
  /// In en, this message translates to:
  /// **'Residential'**
  String get poi_category_residential;

  /// Localized label for poi mon.
  ///
  /// In en, this message translates to:
  /// **'Monday'**
  String get poi_mon;

  /// Localized label for poi tue.
  ///
  /// In en, this message translates to:
  /// **'Tuesday'**
  String get poi_tue;

  /// Localized label for poi wed.
  ///
  /// In en, this message translates to:
  /// **'Wednesday'**
  String get poi_wed;

  /// Localized label for poi thu.
  ///
  /// In en, this message translates to:
  /// **'Thursday'**
  String get poi_thu;

  /// Localized label for poi fri.
  ///
  /// In en, this message translates to:
  /// **'Friday'**
  String get poi_fri;

  /// Localized label for poi sat.
  ///
  /// In en, this message translates to:
  /// **'Saturday'**
  String get poi_sat;

  /// Localized label for poi sun.
  ///
  /// In en, this message translates to:
  /// **'Sunday'**
  String get poi_sun;

  /// Localized label for poi desc dine in.
  ///
  /// In en, this message translates to:
  /// **'Dine-in'**
  String get poi_desc_dine_in;

  /// Localized label for poi desc takeaway.
  ///
  /// In en, this message translates to:
  /// **'Takeaway'**
  String get poi_desc_takeaway;

  /// Localized label for poi desc halal.
  ///
  /// In en, this message translates to:
  /// **'Halal'**
  String get poi_desc_halal;

  /// Localized label for poi desc aircon.
  ///
  /// In en, this message translates to:
  /// **'Air Conditioned'**
  String get poi_desc_aircon;

  /// Localized label for lang name en.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get lang_name_en;

  /// Localized label for lang name ms.
  ///
  /// In en, this message translates to:
  /// **'Malay'**
  String get lang_name_ms;

  /// Localized label for lang name ta.
  ///
  /// In en, this message translates to:
  /// **'Tamil'**
  String get lang_name_ta;

  /// Localized label for lang name zh.
  ///
  /// In en, this message translates to:
  /// **'Chinese (Simplified)'**
  String get lang_name_zh;

  /// Localized label for lang name zhHant.
  ///
  /// In en, this message translates to:
  /// **'Chinese (Traditional)'**
  String get lang_name_zhHant;

  /// Localized label for settings language system.
  ///
  /// In en, this message translates to:
  /// **'System default'**
  String get settings_language_system;

  /// Localized label for language changed announcement.
  ///
  /// In en, this message translates to:
  /// **'Language changed to {language}'**
  String language_changed_announcement(String language);

  /// Localized label for onboarding continue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get onboarding_continue;

  /// Localized label for onboarding step of.
  ///
  /// In en, this message translates to:
  /// **'Step {current} of {total}'**
  String onboarding_step_of(String current, String total);

  /// Localized label for intro skip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get intro_skip;

  /// Localized label for intro next.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get intro_next;

  /// Localized label for intro get started.
  ///
  /// In en, this message translates to:
  /// **'Get started'**
  String get intro_get_started;

  /// Localized label for intro done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get intro_done;

  /// Localized label for intro sample tag.
  ///
  /// In en, this message translates to:
  /// **'SAMPLE'**
  String get intro_sample_tag;

  /// Localized label for intro sample stop.
  ///
  /// In en, this message translates to:
  /// **'Stop {n}'**
  String intro_sample_stop(String n);

  /// Localized label for intro1 title.
  ///
  /// In en, this message translates to:
  /// **'Your campus, in your pocket'**
  String get intro1_title;

  /// Localized label for intro1 body.
  ///
  /// In en, this message translates to:
  /// **'Find places on the campus map and keep your UniMAP links one tap away.'**
  String get intro1_body;

  /// Localized label for intro1 preview label.
  ///
  /// In en, this message translates to:
  /// **'Sample of the campus map and Student Hub links'**
  String get intro1_preview_label;

  /// Localized label for intro2 title.
  ///
  /// In en, this message translates to:
  /// **'Bus times at a glance'**
  String get intro2_title;

  /// Localized label for intro2 body.
  ///
  /// In en, this message translates to:
  /// **'See upcoming buses for your route, and pin a route to a home-screen widget.'**
  String get intro2_body;

  /// Localized label for intro2 preview label.
  ///
  /// In en, this message translates to:
  /// **'Sample of a bus route with stops'**
  String get intro2_preview_label;

  /// Localized label for intro timetable title.
  ///
  /// In en, this message translates to:
  /// **'Your classes, on your terms'**
  String get intro_timetable_title;

  /// Localized label for intro timetable body.
  ///
  /// In en, this message translates to:
  /// **'Pick your group\'s timetable, edit or add classes, set class reminders, and export or share your schedule.'**
  String get intro_timetable_body;

  /// Localized label for intro timetable preview label.
  ///
  /// In en, this message translates to:
  /// **'Sample of My Timetable with classes and reminders'**
  String get intro_timetable_preview_label;

  /// Localized label for intro3 title.
  ///
  /// In en, this message translates to:
  /// **'Your data, your choice'**
  String get intro3_title;

  /// Localized label for intro3 point1.
  ///
  /// In en, this message translates to:
  /// **'No account is needed. Your settings, timetable edits, and reminders stay on this device.'**
  String get intro3_point1;

  /// Localized label for intro3 point2.
  ///
  /// In en, this message translates to:
  /// **'The app asks for location permission only when you tap the button that centers the map on you. Once you allow it, the map shows your position while the app is open.'**
  String get intro3_point2;

  /// Localized label for intro3 point3.
  ///
  /// In en, this message translates to:
  /// **'The map is loaded from Mapbox, which may receive device and network details such as your IP address.'**
  String get intro3_point3;

  /// Localized label for intro3 point4.
  ///
  /// In en, this message translates to:
  /// **'Links and places open outside the app only when you choose to open them.'**
  String get intro3_point4;

  /// Localized label for intro3 consent given.
  ///
  /// In en, this message translates to:
  /// **'You have accepted the current Terms of Service and Privacy Policy.'**
  String get intro3_consent_given;

  /// Localized label for intro3 consent pending.
  ///
  /// In en, this message translates to:
  /// **'You have not accepted the current Terms of Service and Privacy Policy yet.'**
  String get intro3_consent_pending;

  /// Localized label for consent updated notice.
  ///
  /// In en, this message translates to:
  /// **'We updated the Terms of Service and Privacy Policy. Please review and accept them to keep using the app.'**
  String get consent_updated_notice;

  /// Localized label for consent decline hint.
  ///
  /// In en, this message translates to:
  /// **'If you don\'t agree, you can\'t use the app. You can close it at any time.'**
  String get consent_decline_hint;

  /// Localized label for legal copy.
  ///
  /// In en, this message translates to:
  /// **'Copy text'**
  String get legal_copy;

  /// Localized label for legal copied.
  ///
  /// In en, this message translates to:
  /// **'Copied to clipboard'**
  String get legal_copied;

  /// Localized label for legal email support.
  ///
  /// In en, this message translates to:
  /// **'Email support'**
  String get legal_email_support;

  /// Localized label for legal email copied.
  ///
  /// In en, this message translates to:
  /// **'No mail app found. Address copied: {email}'**
  String legal_email_copied(String email);

  /// Last updated line shown on legal document screens.
  ///
  /// In en, this message translates to:
  /// **'Last Updated: {date}'**
  String legal_last_updated(String date);

  /// Localized label for settings replay intro.
  ///
  /// In en, this message translates to:
  /// **'Replay intro'**
  String get settings_replay_intro;

  /// Localized label for settings data header.
  ///
  /// In en, this message translates to:
  /// **'Your data'**
  String get settings_data_header;

  /// Localized label for settings reset data.
  ///
  /// In en, this message translates to:
  /// **'Reset app data'**
  String get settings_reset_data;

  /// Localized label for reset title.
  ///
  /// In en, this message translates to:
  /// **'Reset app data?'**
  String get reset_title;

  /// Localized label for reset body.
  ///
  /// In en, this message translates to:
  /// **'This erases the settings and choices saved on this device, including your language, theme, map filters, pinned bus route, timetable group and edits, class reminders and your acceptance of the Terms and Privacy Policy. You\'ll see the welcome and consent screens again. This can\'t be undone.'**
  String get reset_body;

  /// Localized label for reset confirm.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get reset_confirm;

  /// Localized label for reset error.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t reset the app data. Please try again.'**
  String get reset_error;

  /// Localized label for timetable title.
  ///
  /// In en, this message translates to:
  /// **'My Timetable'**
  String get timetable_title;

  /// Localized label for timetable setup title.
  ///
  /// In en, this message translates to:
  /// **'Set up your timetable'**
  String get timetable_setup_title;

  /// Localized label for timetable card next.
  ///
  /// In en, this message translates to:
  /// **'Next class'**
  String get timetable_card_next;

  /// Localized label for timetable card now.
  ///
  /// In en, this message translates to:
  /// **'In progress'**
  String get timetable_card_now;

  /// Localized label for timetable card none.
  ///
  /// In en, this message translates to:
  /// **'No classes coming up'**
  String get timetable_card_none;

  /// Localized label for timetable today.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get timetable_today;

  /// Localized label for timetable tomorrow.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow'**
  String get timetable_tomorrow;

  /// Localized label for timetable room.
  ///
  /// In en, this message translates to:
  /// **'Room {room}'**
  String timetable_room(String room);

  /// Localized label for timetable no classes day.
  ///
  /// In en, this message translates to:
  /// **'No classes on this day.'**
  String get timetable_no_classes_day;

  /// Localized label for timetable blank empty title.
  ///
  /// In en, this message translates to:
  /// **'Your timetable is empty'**
  String get timetable_blank_empty_title;

  /// Localized label for timetable blank empty body.
  ///
  /// In en, this message translates to:
  /// **'Add your classes one at a time.'**
  String get timetable_blank_empty_body;

  /// Localized label for timetable choose group.
  ///
  /// In en, this message translates to:
  /// **'Choose group'**
  String get timetable_choose_group;

  /// Localized label for timetable change group.
  ///
  /// In en, this message translates to:
  /// **'Change group'**
  String get timetable_change_group;

  /// Localized label for timetable stale title.
  ///
  /// In en, this message translates to:
  /// **'Your timetable was updated'**
  String get timetable_stale_title;

  /// Localized label for timetable stale body.
  ///
  /// In en, this message translates to:
  /// **'Your saved group is not in the latest timetable. Please choose it again.'**
  String get timetable_stale_body;

  /// Localized label for timetable load error.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load the timetable.'**
  String get timetable_load_error;

  /// Localized label for timetable picker semester.
  ///
  /// In en, this message translates to:
  /// **'Choose semester'**
  String get timetable_picker_semester;

  /// Localized label for timetable picker programme.
  ///
  /// In en, this message translates to:
  /// **'Choose programme'**
  String get timetable_picker_programme;

  /// Localized label for timetable picker group.
  ///
  /// In en, this message translates to:
  /// **'Choose group'**
  String get timetable_picker_group;

  /// Localized label for timetable picker search.
  ///
  /// In en, this message translates to:
  /// **'Search programme code'**
  String get timetable_picker_search;

  /// Localized label for timetable picker groups count.
  ///
  /// In en, this message translates to:
  /// **'Groups: {count}'**
  String timetable_picker_groups_count(String count);

  /// Localized label for timetable picker group summary.
  ///
  /// In en, this message translates to:
  /// **'{count} classes · {subjects}'**
  String timetable_picker_group_summary(String count, String subjects);

  /// Localized label for timetable picker preview.
  ///
  /// In en, this message translates to:
  /// **'Are these your classes?'**
  String get timetable_picker_preview;

  /// Localized label for timetable picker confirm.
  ///
  /// In en, this message translates to:
  /// **'Use this timetable'**
  String get timetable_picker_confirm;

  /// Localized label for timetable picker no results.
  ///
  /// In en, this message translates to:
  /// **'No programme matches your search.'**
  String get timetable_picker_no_results;

  /// Localized label for timetable blank title.
  ///
  /// In en, this message translates to:
  /// **'Start blank'**
  String get timetable_blank_title;

  /// Localized label for timetable blank desc.
  ///
  /// In en, this message translates to:
  /// **'Not listed? Add your own classes without an official group.'**
  String get timetable_blank_desc;

  /// Localized label for timetable kind lecture.
  ///
  /// In en, this message translates to:
  /// **'Lecture'**
  String get timetable_kind_lecture;

  /// Localized label for timetable kind lab.
  ///
  /// In en, this message translates to:
  /// **'Lab'**
  String get timetable_kind_lab;

  /// Localized label for timetable kind tutorial.
  ///
  /// In en, this message translates to:
  /// **'Tutorial'**
  String get timetable_kind_tutorial;

  /// Localized label for timetable kind online.
  ///
  /// In en, this message translates to:
  /// **'Online'**
  String get timetable_kind_online;

  /// Localized label for reminders title.
  ///
  /// In en, this message translates to:
  /// **'Class reminders'**
  String get reminders_title;

  /// Localized label for reminders switch.
  ///
  /// In en, this message translates to:
  /// **'Remind me before class'**
  String get reminders_switch;

  /// Localized label for reminders lead label.
  ///
  /// In en, this message translates to:
  /// **'Minutes before class'**
  String get reminders_lead_label;

  /// Localized label for reminders lead a11y.
  ///
  /// In en, this message translates to:
  /// **'{minutes} minutes before class'**
  String reminders_lead_a11y(String minutes);

  /// Localized label for reminders blocked.
  ///
  /// In en, this message translates to:
  /// **'Notifications are blocked for this app. Allow them in your phone\'s settings to get reminders.'**
  String get reminders_blocked;

  /// Localized label for reminders need group.
  ///
  /// In en, this message translates to:
  /// **'Choose your timetable group first.'**
  String get reminders_need_group;

  /// Localized label for settings timetable header.
  ///
  /// In en, this message translates to:
  /// **'Timetable'**
  String get settings_timetable_header;

  /// Localized label for reminder channel name.
  ///
  /// In en, this message translates to:
  /// **'Class reminders'**
  String get reminder_channel_name;

  /// Localized label for reminder channel desc.
  ///
  /// In en, this message translates to:
  /// **'Reminders shortly before your classes start.'**
  String get reminder_channel_desc;

  /// Localized label for reminder body.
  ///
  /// In en, this message translates to:
  /// **'Starts at {time} · {room}'**
  String reminder_body(String room, String time);

  /// Localized label for reminder body no room.
  ///
  /// In en, this message translates to:
  /// **'Starts at {time}'**
  String reminder_body_no_room(String time);

  /// Localized label for reminder refresh title.
  ///
  /// In en, this message translates to:
  /// **'Keep your class reminders on'**
  String get reminder_refresh_title;

  /// Localized label for reminder refresh body.
  ///
  /// In en, this message translates to:
  /// **'Open the app to refresh your reminders.'**
  String get reminder_refresh_body;

  /// Localized label for timetable day 1.
  ///
  /// In en, this message translates to:
  /// **'Monday'**
  String get timetable_day_1;

  /// Localized label for timetable day short 1.
  ///
  /// In en, this message translates to:
  /// **'Mon'**
  String get timetable_day_short_1;

  /// Localized label for timetable day 2.
  ///
  /// In en, this message translates to:
  /// **'Tuesday'**
  String get timetable_day_2;

  /// Localized label for timetable day short 2.
  ///
  /// In en, this message translates to:
  /// **'Tue'**
  String get timetable_day_short_2;

  /// Localized label for timetable day 3.
  ///
  /// In en, this message translates to:
  /// **'Wednesday'**
  String get timetable_day_3;

  /// Localized label for timetable day short 3.
  ///
  /// In en, this message translates to:
  /// **'Wed'**
  String get timetable_day_short_3;

  /// Localized label for timetable day 4.
  ///
  /// In en, this message translates to:
  /// **'Thursday'**
  String get timetable_day_4;

  /// Localized label for timetable day short 4.
  ///
  /// In en, this message translates to:
  /// **'Thu'**
  String get timetable_day_short_4;

  /// Localized label for timetable day 5.
  ///
  /// In en, this message translates to:
  /// **'Friday'**
  String get timetable_day_5;

  /// Localized label for timetable day short 5.
  ///
  /// In en, this message translates to:
  /// **'Fri'**
  String get timetable_day_short_5;

  /// Localized label for timetable day 6.
  ///
  /// In en, this message translates to:
  /// **'Saturday'**
  String get timetable_day_6;

  /// Localized label for timetable day short 6.
  ///
  /// In en, this message translates to:
  /// **'Sat'**
  String get timetable_day_short_6;

  /// Localized label for timetable day 7.
  ///
  /// In en, this message translates to:
  /// **'Sunday'**
  String get timetable_day_7;

  /// Localized label for timetable day short 7.
  ///
  /// In en, this message translates to:
  /// **'Sun'**
  String get timetable_day_short_7;

  /// Localized label for common retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get common_retry;

  /// Localized label for timetable edit title.
  ///
  /// In en, this message translates to:
  /// **'Edit class'**
  String get timetable_edit_title;

  /// Localized label for timetable add title.
  ///
  /// In en, this message translates to:
  /// **'Add class'**
  String get timetable_add_title;

  /// Localized label for timetable field name.
  ///
  /// In en, this message translates to:
  /// **'Subject'**
  String get timetable_field_name;

  /// Localized label for timetable field room.
  ///
  /// In en, this message translates to:
  /// **'Room (optional)'**
  String get timetable_field_room;

  /// Localized label for timetable field day.
  ///
  /// In en, this message translates to:
  /// **'Day'**
  String get timetable_field_day;

  /// Localized label for timetable field type.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get timetable_field_type;

  /// Localized label for timetable field start.
  ///
  /// In en, this message translates to:
  /// **'Starts'**
  String get timetable_field_start;

  /// Localized label for timetable field end.
  ///
  /// In en, this message translates to:
  /// **'Ends'**
  String get timetable_field_end;

  /// Localized label for timetable kind other.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get timetable_kind_other;

  /// Localized label for timetable save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get timetable_save;

  /// Localized label for timetable delete.
  ///
  /// In en, this message translates to:
  /// **'Remove class'**
  String get timetable_delete;

  /// Localized label for timetable reset class.
  ///
  /// In en, this message translates to:
  /// **'Reset to official'**
  String get timetable_reset_class;

  /// Localized label for timetable reset all.
  ///
  /// In en, this message translates to:
  /// **'Reset all changes'**
  String get timetable_reset_all;

  /// Localized label for timetable reset all title.
  ///
  /// In en, this message translates to:
  /// **'Reset all changes?'**
  String get timetable_reset_all_title;

  /// Localized label for timetable reset all body.
  ///
  /// In en, this message translates to:
  /// **'Your edits, added classes and removed classes will go back to the official timetable.'**
  String get timetable_reset_all_body;

  /// Localized label for timetable error name.
  ///
  /// In en, this message translates to:
  /// **'Enter a subject name.'**
  String get timetable_error_name;

  /// Localized label for timetable error time.
  ///
  /// In en, this message translates to:
  /// **'The end time must be after the start time.'**
  String get timetable_error_time;

  /// Localized label for timetable conflict.
  ///
  /// In en, this message translates to:
  /// **'Overlaps with {subject}, {time}.'**
  String timetable_conflict(String subject, String time);

  /// Localized label for timetable removed.
  ///
  /// In en, this message translates to:
  /// **'Class removed'**
  String get timetable_removed;

  /// Localized label for timetable undo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get timetable_undo;

  /// Localized label for timetable edit hint.
  ///
  /// In en, this message translates to:
  /// **'Tap a class to edit it.'**
  String get timetable_edit_hint;

  /// Localized label for reminders pause.
  ///
  /// In en, this message translates to:
  /// **'Pause reminders'**
  String get reminders_pause;

  /// Localized label for reminders paused until.
  ///
  /// In en, this message translates to:
  /// **'Paused through {date}'**
  String reminders_paused_until(String date);

  /// Localized label for reminders resume.
  ///
  /// In en, this message translates to:
  /// **'Resume reminders'**
  String get reminders_resume;

  /// Localized label for reminders help title.
  ///
  /// In en, this message translates to:
  /// **'Reminders not arriving?'**
  String get reminders_help_title;

  /// Localized label for reminders help body.
  ///
  /// In en, this message translates to:
  /// **'Some phones delay or block notifications to save battery. Allow this app to run in the background and turn off battery optimisation for it in your phone\'s settings. Reminders are set for the next three weeks, so open the app now and then to keep them going.'**
  String get reminders_help_body;

  /// Localized label for reminders diag allowed.
  ///
  /// In en, this message translates to:
  /// **'Notifications allowed'**
  String get reminders_diag_allowed;

  /// Localized label for reminders diag scheduled.
  ///
  /// In en, this message translates to:
  /// **'Reminders scheduled'**
  String get reminders_diag_scheduled;

  /// Localized label for reminders diag next.
  ///
  /// In en, this message translates to:
  /// **'Next reminder'**
  String get reminders_diag_next;

  /// Localized label for reminders diag data.
  ///
  /// In en, this message translates to:
  /// **'Timetable data'**
  String get reminders_diag_data;

  /// Localized label for common yes.
  ///
  /// In en, this message translates to:
  /// **'Yes'**
  String get common_yes;

  /// Localized label for common no.
  ///
  /// In en, this message translates to:
  /// **'No'**
  String get common_no;

  /// Localized label for timetable orphans.
  ///
  /// In en, this message translates to:
  /// **'{count} of your changes no longer match the updated timetable and are not shown.'**
  String timetable_orphans(String count);

  /// Localized label for timetable orphans discard.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get timetable_orphans_discard;

  /// Localized label for timetable drifted.
  ///
  /// In en, this message translates to:
  /// **'The official timetable has changed for {count} of the classes you edited. Your version is still shown.'**
  String timetable_drifted(String count);

  /// Localized label for timetable drifted keep.
  ///
  /// In en, this message translates to:
  /// **'Keep mine'**
  String get timetable_drifted_keep;

  /// Localized label for timetable drifted official.
  ///
  /// In en, this message translates to:
  /// **'Use official'**
  String get timetable_drifted_official;

  /// Localized label for timetable switch title.
  ///
  /// In en, this message translates to:
  /// **'Switch timetable?'**
  String get timetable_switch_title;

  /// Localized label for timetable switch body.
  ///
  /// In en, this message translates to:
  /// **'Your edits and removed classes for this timetable will be deleted ({count}). This can\'t be undone.'**
  String timetable_switch_body(String count);

  /// Localized label for timetable switch confirm.
  ///
  /// In en, this message translates to:
  /// **'Switch and delete'**
  String get timetable_switch_confirm;

  /// Localized label for timetable changes title.
  ///
  /// In en, this message translates to:
  /// **'My changes'**
  String get timetable_changes_title;

  /// Localized label for timetable changes entry.
  ///
  /// In en, this message translates to:
  /// **'My changes ({count})'**
  String timetable_changes_entry(String count);

  /// Localized label for timetable changes empty.
  ///
  /// In en, this message translates to:
  /// **'You haven\'t changed anything yet. Tap a class on your timetable to edit it.'**
  String get timetable_changes_empty;

  /// Localized label for timetable changes edited.
  ///
  /// In en, this message translates to:
  /// **'Edited classes ({count})'**
  String timetable_changes_edited(String count);

  /// Localized label for timetable changes removed.
  ///
  /// In en, this message translates to:
  /// **'Removed classes ({count})'**
  String timetable_changes_removed(String count);

  /// Localized label for timetable changes added.
  ///
  /// In en, this message translates to:
  /// **'Classes you added ({count})'**
  String timetable_changes_added(String count);

  /// Localized label for timetable changes official value.
  ///
  /// In en, this message translates to:
  /// **'Official: {value}'**
  String timetable_changes_official_value(String value);

  /// Localized label for timetable changes yours value.
  ///
  /// In en, this message translates to:
  /// **'Yours: {value}'**
  String timetable_changes_yours_value(String value);

  /// Localized label for timetable changes compare.
  ///
  /// In en, this message translates to:
  /// **'{field}: official {official}, yours {mine}'**
  String timetable_changes_compare(String field, String mine, String official);

  /// Localized label for timetable changes official changed.
  ///
  /// In en, this message translates to:
  /// **'The official class has changed since you edited it.'**
  String get timetable_changes_official_changed;

  /// Localized label for timetable changes restore.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get timetable_changes_restore;

  /// Localized label for timetable changes room.
  ///
  /// In en, this message translates to:
  /// **'Room'**
  String get timetable_changes_room;

  /// Localized label for timetable changes time.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get timetable_changes_time;

  /// Localized label for timetable changes no room.
  ///
  /// In en, this message translates to:
  /// **'No room'**
  String get timetable_changes_no_room;

  /// Localized label for timetable changes action for.
  ///
  /// In en, this message translates to:
  /// **'{action}: {name}'**
  String timetable_changes_action_for(String action, String name);

  /// Localized label for timetable note edited.
  ///
  /// In en, this message translates to:
  /// **'Edited'**
  String get timetable_note_edited;

  /// Localized label for timetable note added.
  ///
  /// In en, this message translates to:
  /// **'Added by you'**
  String get timetable_note_added;

  /// Localized label for timetable disclaimer.
  ///
  /// In en, this message translates to:
  /// **'Based on the official timetable and subject to change. Check with your faculty or school for the latest.'**
  String get timetable_disclaimer;

  /// Localized label for reminders exact off.
  ///
  /// In en, this message translates to:
  /// **'Reminders may arrive several minutes late. Allow \"Alarms & reminders\" for this app so they arrive on time.'**
  String get reminders_exact_off;

  /// Localized label for reminders exact allow.
  ///
  /// In en, this message translates to:
  /// **'Allow on-time reminders'**
  String get reminders_exact_allow;

  /// Localized label for reminders diag exact.
  ///
  /// In en, this message translates to:
  /// **'Delivered on time'**
  String get reminders_diag_exact;

  /// Localized label for reminders help battery.
  ///
  /// In en, this message translates to:
  /// **'On Samsung, Xiaomi, Oppo and similar phones, set this app\'s battery use to Unrestricted and remove it from any \"sleeping apps\" list. Names vary by phone.'**
  String get reminders_help_battery;

  /// Localized label for ws exact note.
  ///
  /// In en, this message translates to:
  /// **'The widget\'s countdown and next stop can lag by several minutes. Allow \"Alarms & reminders\" for this app to keep them on time.'**
  String get ws_exact_note;

  /// Localized label for ws exact allow.
  ///
  /// In en, this message translates to:
  /// **'Allow on-time updates'**
  String get ws_exact_allow;

  /// Localized label for timetable keep toggle.
  ///
  /// In en, this message translates to:
  /// **'Keep my added classes ({count})'**
  String timetable_keep_toggle(String count);

  /// Localized label for timetable keep confirm.
  ///
  /// In en, this message translates to:
  /// **'Switch'**
  String get timetable_keep_confirm;

  /// Localized label for calendar export title.
  ///
  /// In en, this message translates to:
  /// **'Add to calendar'**
  String get calendar_export_title;

  /// Localized label for calendar export failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t add the timetable to your calendar.'**
  String get calendar_export_failed;

  /// Localized label for timetable more options.
  ///
  /// In en, this message translates to:
  /// **'More options'**
  String get timetable_more_options;

  /// Localized label for timetable share title.
  ///
  /// In en, this message translates to:
  /// **'Share timetable'**
  String get timetable_share_title;

  /// Localized label for timetable share subject.
  ///
  /// In en, this message translates to:
  /// **'My timetable'**
  String get timetable_share_subject;

  /// Localized label for timetable share failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t share the timetable.'**
  String get timetable_share_failed;

  /// Localized label for timetable import title.
  ///
  /// In en, this message translates to:
  /// **'Import timetable'**
  String get timetable_import_title;

  /// Localized label for timetable import confirm title.
  ///
  /// In en, this message translates to:
  /// **'Import this timetable?'**
  String get timetable_import_confirm_title;

  /// Localized label for timetable import confirm body.
  ///
  /// In en, this message translates to:
  /// **'{group} · {semester}\nChanges: {changes}. Added classes: {added}.'**
  String timetable_import_confirm_body(
    String added,
    String changes,
    String group,
    String semester,
  );

  /// Localized label for timetable import confirm blank.
  ///
  /// In en, this message translates to:
  /// **'Your own timetable, no official group\nAdded classes: {added}.'**
  String timetable_import_confirm_blank(String added);

  /// Localized label for timetable import replaces.
  ///
  /// In en, this message translates to:
  /// **'This replaces your current timetable and any changes you made to it.'**
  String get timetable_import_replaces;

  /// Localized label for timetable import confirm.
  ///
  /// In en, this message translates to:
  /// **'Import'**
  String get timetable_import_confirm;

  /// Localized label for timetable import done.
  ///
  /// In en, this message translates to:
  /// **'Timetable imported.'**
  String get timetable_import_done;

  /// Localized label for timetable import not a timetable.
  ///
  /// In en, this message translates to:
  /// **'That file isn\'t a Blue Pocket timetable.'**
  String get timetable_import_not_a_timetable;

  /// Localized label for timetable import newer.
  ///
  /// In en, this message translates to:
  /// **'That timetable was made with a newer version of the app. Update the app and try again.'**
  String get timetable_import_newer;

  /// Localized label for timetable import unknown group.
  ///
  /// In en, this message translates to:
  /// **'This app doesn\'t have that group\'s timetable. Update the app and try again.'**
  String get timetable_import_unknown_group;

  /// Localized label for timetable import too big.
  ///
  /// In en, this message translates to:
  /// **'That file is too large to be a timetable.'**
  String get timetable_import_too_big;

  /// Localized label for timetable import invalid.
  ///
  /// In en, this message translates to:
  /// **'That timetable file is damaged or has values the app can\'t use.'**
  String get timetable_import_invalid;

  /// Localized label for timetable import read failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t import that file.'**
  String get timetable_import_read_failed;

  /// Localized label for timetable save title.
  ///
  /// In en, this message translates to:
  /// **'Save a copy'**
  String get timetable_save_title;

  /// Localized label for timetable save done.
  ///
  /// In en, this message translates to:
  /// **'Timetable saved.'**
  String get timetable_save_done;

  /// Localized label for timetable save failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save the timetable.'**
  String get timetable_save_failed;

  /// Localized label for timetable share send.
  ///
  /// In en, this message translates to:
  /// **'Send to a friend'**
  String get timetable_share_send;

  /// Localized label for timetable share send desc.
  ///
  /// In en, this message translates to:
  /// **'Share the file in WhatsApp, Telegram or any app'**
  String get timetable_share_send_desc;

  /// Localized label for calendar export desc.
  ///
  /// In en, this message translates to:
  /// **'Add your classes to Google or Apple Calendar'**
  String get calendar_export_desc;

  /// Localized label for timetable save desc.
  ///
  /// In en, this message translates to:
  /// **'Keep the timetable file on this phone'**
  String get timetable_save_desc;

  /// Localized label for timetable import desc.
  ///
  /// In en, this message translates to:
  /// **'Use a file a friend sent you'**
  String get timetable_import_desc;

  /// Localized label for reminders menu desc.
  ///
  /// In en, this message translates to:
  /// **'Get a notification before each class'**
  String get reminders_menu_desc;

  /// Localized label for timetable change desc.
  ///
  /// In en, this message translates to:
  /// **'Switch to another group\'s timetable'**
  String get timetable_change_desc;

  /// Localized label for place richiamo coffee.
  ///
  /// In en, this message translates to:
  /// **'Richiamo Coffee UniMAP'**
  String get place_richiamo_coffee;

  /// Localized label for place summer cafe.
  ///
  /// In en, this message translates to:
  /// **'Summer Cafe'**
  String get place_summer_cafe;

  /// Localized label for place he and she coffee.
  ///
  /// In en, this message translates to:
  /// **'He & She Coffee'**
  String get place_he_and_she_coffee;

  /// Localized label for about feedback prompt.
  ///
  /// In en, this message translates to:
  /// **'Describe your issue here:'**
  String get about_feedback_prompt;

  /// Localized label for timetable level bachelor.
  ///
  /// In en, this message translates to:
  /// **'Bachelor'**
  String get timetable_level_bachelor;

  /// Localized label for timetable level diploma.
  ///
  /// In en, this message translates to:
  /// **'Diploma'**
  String get timetable_level_diploma;

  /// Localized label for timetable semester label.
  ///
  /// In en, this message translates to:
  /// **'{level}, Semester {number}'**
  String timetable_semester_label(String level, String number);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'ms', 'ta', 'zh'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when language+script codes are specified.
  switch (locale.languageCode) {
    case 'zh':
      {
        switch (locale.scriptCode) {
          case 'Hant':
            return AppLocalizationsZhHant();
        }
        break;
      }
  }

  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'ms':
      return AppLocalizationsMs();
    case 'ta':
      return AppLocalizationsTa();
    case 'zh':
      return AppLocalizationsZh();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
