// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get nav_map => 'Campus Map';

  @override
  String get nav_transit => 'Transit';

  @override
  String get nav_hub => 'Student Hub';

  @override
  String get nav_settings => 'Settings';

  @override
  String get consent_title => 'Before you get started';

  @override
  String consent_body(String appName) {
    return '$appName is an independent, unofficial companion app for UniMAP students. We are not affiliated with or endorsed by the university.';
  }

  @override
  String get consent_tos => 'Terms of Service';

  @override
  String get consent_privacy => 'Privacy Policy';

  @override
  String get consent_checkbox =>
      'I have read and agree to the Terms of Service and Privacy Policy.';

  @override
  String get consent_agree => 'Agree & Continue';

  @override
  String get consent_docs_english_note =>
      'Please note: The official legal documents are provided in English.';

  @override
  String get consent_err_save =>
      'We couldn\'t save your choice. Please try again.';

  @override
  String get campus_pauh_putra => 'Pauh Putra';

  @override
  String get campus_unicity => 'Uniciti Alam';

  @override
  String get campus_kangar => 'Kangar City';

  @override
  String get campus_simpang_empat => 'Simpang Empat';

  @override
  String get campus_others => 'Others';

  @override
  String get place_bus_terminal_pauh => 'Central Bus Station (PFI)';

  @override
  String get place_pfi_1 =>
      'Tunku Abdul Rahman Residential College (PFI 1 / KKTAR)';

  @override
  String get place_pfi_2 =>
      'Tuanku Tengku Fauziah Residential College (PFI 2 / KKTTF)';

  @override
  String get place_irc => 'International Residential College (IRC)';

  @override
  String get place_dk => 'Lecture Hall (DK)';

  @override
  String get place_dewan_ilmu => 'Dewan Ilmu';

  @override
  String get place_ptsfp => 'Tuanku Syed Faizuddin Putra Library (PTSFP)';

  @override
  String get place_canselori => 'Canselori';

  @override
  String get place_dewan_tuanku_canselor => 'Dewan Tuanku Canselor';

  @override
  String get place_student_affairs =>
      'Student Affairs & Alumni Department (HEPA)';

  @override
  String get place_bumita => 'Pauh Putra Residential College (Bumita)';

  @override
  String get place_cafeteria_pfi_2 => 'Cafeteria PFI 2';

  @override
  String get place_fkc => 'Faculty of Intelligent Computing (FKC)';

  @override
  String get place_imk => 'Institute of Engineering Mathematics (IMK)';

  @override
  String get place_fkten =>
      'Faculty of Electronic Engineering & Technology (FKTEN)';

  @override
  String get place_fkte =>
      'Faculty of Electrical Engineering & Technology (FKTE)';

  @override
  String get place_fktm =>
      'Faculty of Mechanical Engineering & Technology (FKTM)';

  @override
  String get place_pku => 'University Health Centre (PKU)';

  @override
  String get place_tasik_alumni => 'Alumni Lake';

  @override
  String get place_pasar_pauh => 'Pauh Putra Market';

  @override
  String get place_human_dev_center => 'Islamic and Human Development Centre';

  @override
  String get place_fktm_fkte => 'FKTM / FKTE';

  @override
  String get place_kwsp_admin => 'KWSP Administration';

  @override
  String get place_pusat_koko => 'Co-curricular Centre';

  @override
  String get place_dewan_kg => 'Kubang Gajah Multipurpose Hall';

  @override
  String get place_paintball_park => 'Paintball Park';

  @override
  String get place_markas_palapes => 'Palapes Headquarters (ROTU)';

  @override
  String get place_seriab_admin => 'Seriab Administration';

  @override
  String get place_kptag =>
      'Tan Sri Aishah Ghani Residential College (KKG / KPTAG)';

  @override
  String get place_fktk =>
      'Faculty of Chemical Engineering and Technology (FKTK)';

  @override
  String get place_fkta => 'Faculty of Civil Engineering and Technology (FKTA)';

  @override
  String get place_kppj_1 => 'Jejawi Learning Complex 1 (KPPJ 1 / IKOM)';

  @override
  String get place_kppj_2 => 'Jejawi Learning Complex 2 (KPPJ 2 / Muhibbah)';

  @override
  String get place_kppj_3 => 'Jejawi Learning Complex 3 (KPPJ 3 / Dragon)';

  @override
  String get place_pssk => 'Social Sciences and Humanities Library (PSSK)';

  @override
  String get place_ikdm => 'IKOM / Kubang Gajah / Dragon / Muhibbah';

  @override
  String get place_dragon_muhibbah => 'Dragon / Muhibbah (KPPJ 3 / KPPJ 2)';

  @override
  String get place_unicity_fitness => 'Unicity Fitness';

  @override
  String get place_kpua => 'Uniciti Alam Residential College (KPUA)';

  @override
  String get place_INSAT => 'Institute of Sustainable Agrotechnology (INSAT)';

  @override
  String get place_fpk => 'Faculty of Business and Communication (FPK)';

  @override
  String get place_kptaab =>
      'Tun Abdullah Ahmad Badawi Residential College (KKI / KPTAAB)';

  @override
  String get place_bus_terminal_simpang4 => 'Simpang Empat Bus Station';

  @override
  String get place_cmart => 'C-Mart (Arau)';

  @override
  String get place_kangar_jaya => 'Kangar Jaya';

  @override
  String get place_pusat_sukan => 'Sports Centre (Pusat Sukan)';

  @override
  String get map_switch_campus => 'Switch campus';

  @override
  String get map_center_on_me => 'Center on my location';

  @override
  String get map_follow_heading => 'Follow my heading';

  @override
  String get map_follow_location => 'Follow my location';

  @override
  String get map_stop_following => 'Stop following';

  @override
  String get map_announce_centered => 'Centered on your location.';

  @override
  String get map_announce_following_heading =>
      'Following your heading. The map turns as you turn.';

  @override
  String get map_announce_following_location => 'Following your location.';

  @override
  String get map_announce_follow_stopped => 'Stopped following.';

  @override
  String get map_err_follow_failed =>
      'Couldn\'t follow your location. Check that location is on, then try again.';

  @override
  String get map_err_follow_service_off =>
      'Location was turned off, so following stopped.';

  @override
  String get settings_map_view_header => 'Map view';

  @override
  String get settings_map_view_2d => '2D';

  @override
  String get settings_map_view_3d => '3D';

  @override
  String get settings_map_view_2d_desc => 'Flat map, no tilt';

  @override
  String get settings_map_view_3d_desc => 'Tilted map with 3D buildings';

  @override
  String get map_search_hint => 'Search places...';

  @override
  String get map_dialog_open_in_maps => 'Open in Maps';

  @override
  String get map_err_enable_location =>
      'Please enable location services to use this feature.';

  @override
  String get map_err_permission_denied => 'Location permission denied.';

  @override
  String get map_err_permission_denied_forever =>
      'Location access is turned off for this app. You can enable it in your device Settings.';

  @override
  String get map_action_open_settings => 'Open Settings';

  @override
  String get map_err_location_timeout =>
      'We couldn\'t pinpoint your location in time. Please try again.';

  @override
  String get map_err_get_location =>
      'Unable to find your current location. Please try again.';

  @override
  String get map_err_outside_bounds =>
      'Looks like you\'re outside the campus map area, so we\'ve centered the map on your selected campus instead.';

  @override
  String map_nearby_announcement(String list) {
    return 'Centered on your location. Nearby: $list.';
  }

  @override
  String get map_nearby_announcement_empty =>
      'Centered on your location. No points of interest nearby.';

  @override
  String get map_err_open_maps => 'Could not open the maps app.';

  @override
  String get map_err_open_maps_detail => 'Could not open the maps app.';

  @override
  String get map_err_load_failed =>
      'Couldn\'t load the map. Check your connection and try again.';

  @override
  String get map_action_retry => 'Retry';

  @override
  String get map_search_no_results => 'No matching locations found';

  @override
  String get map_search_clear => 'Clear search';

  @override
  String get common_dismiss => 'Dismiss';

  @override
  String get map_search_current_suffix => '(Current)';

  @override
  String get map_search_result_one => '1 result';

  @override
  String map_search_results_count(String count) {
    return '$count results';
  }

  @override
  String get transit_title => 'Transit Tracker';

  @override
  String get transit_notice_main =>
      'Bus times follow the operators\' schedule and are not live bus tracking, so they may change. Try to arrive at your bus stop about 15 minutes early.';

  @override
  String transit_notice_friday_on(String break_time) {
    return 'Service is paused from $break_time for Friday prayers.';
  }

  @override
  String get transit_route_a => 'Route A';

  @override
  String get transit_route_b => 'Route B';

  @override
  String get transit_route_c => 'Route IRC: IRC → Campus Alam Zone';

  @override
  String get transit_route_c_return => 'Route IRC: Campus Alam Zone → IRC';

  @override
  String get transit_route_pauh_putra_wangulu => 'Pauh Putra → Wang Ulu';

  @override
  String get transit_route_pauh_putra_simpang_4 => 'Pauh Putra → Simpang Empat';

  @override
  String get transit_route_pauh_putra_uniciti => 'Pauh Putra → Uniciti Alam';

  @override
  String get transit_route_pauh_putra_cmart => 'Pauh Putra → C-Mart Arau';

  @override
  String get transit_route_irc_pusat_sukan => 'IRC / Bumita → Pusat Sukan';

  @override
  String get transit_route_pusat_sukan_irc => 'Pusat Sukan → IRC / Bumita';

  @override
  String get transit_route_pfi_pusat_sukan => 'PFI 1 / PFI 2 → Pusat Sukan';

  @override
  String get transit_route_pusat_sukan_pfi => 'Pusat Sukan → PFI 1 / PFI 2';

  @override
  String get transit_route_wangulu_pauh_putra => 'Wang Ulu → Pauh Putra';

  @override
  String get transit_route_wangulu_kubang_gajah => 'Wang Ulu → Kubang Gajah';

  @override
  String get transit_route_kubang_gajah_wangulu => 'Kubang Gajah → Wang Ulu';

  @override
  String get transit_route_wangulu_kangar_jaya => 'Wang Ulu → Kangar Jaya';

  @override
  String get transit_route_ikom_uniciti => 'IKOM Jejawi → Uniciti Alam';

  @override
  String get transit_route_kubang_gajah_simpang_4 =>
      'Kubang Gajah → Simpang Empat';

  @override
  String get transit_route_uniciti_pauh_putra => 'Uniciti Alam → Pauh Putra';

  @override
  String get transit_route_uniciti_ikom => 'Uniciti Alam → IKOM Jejawi';

  @override
  String get transit_route_uniciti_kangar_jaya => 'Uniciti Alam → Kangar Jaya';

  @override
  String get transit_route_simpang_4_pauh_putra => 'Simpang Empat → Pauh Putra';

  @override
  String get transit_route_simpang_4_kubang_gajah =>
      'Simpang Empat → Kubang Gajah';

  @override
  String get transit_route_simpang_4_kangar_jaya =>
      'Simpang Empat → Kangar Jaya';

  @override
  String get transit_route_kangar_jaya_wangulu => 'Kangar Jaya → Wang Ulu';

  @override
  String get transit_route_kangar_jaya_uniciti => 'Kangar Jaya → Uniciti Alam';

  @override
  String get transit_route_kangar_jaya_simpang_4 =>
      'Kangar Jaya → Simpang Empat';

  @override
  String get transit_route_cmart_pauh_putra => 'C-Mart Arau → Pauh Putra';

  @override
  String get transit_no_services => 'No buses are running on this route today.';

  @override
  String transit_service_starts(String time) {
    return 'Buses start running at $time today.';
  }

  @override
  String transit_service_ended(String time) {
    return 'Bus service has ended for today. The last bus departed at $time.';
  }

  @override
  String get transit_current_bus => 'Current Bus';

  @override
  String get transit_next_bus => 'Next Bus';

  @override
  String get widget_following_bus => 'Following Bus';

  @override
  String get widget_next_stop => 'Next Stop';

  @override
  String get widget_departing_from => 'Departing';

  @override
  String transit_departs_in(String min) {
    return 'Departs in $min min';
  }

  @override
  String get transit_route_completed => 'Service Ended';

  @override
  String get transit_route_sequence => 'Route Sequence';

  @override
  String get transit_departure_point => 'Departure Point';

  @override
  String get transit_final_stop => 'Final Stop';

  @override
  String get transit_stop => 'Stop';

  @override
  String get transit_stop_map_confirm_title => 'View on map?';

  @override
  String transit_stop_map_confirm_body(String stop) {
    return 'Jump to $stop on the campus map?';
  }

  @override
  String get transit_stop_map_confirm_action => 'View on Map';

  @override
  String transit_stop_no_pin(String stop) {
    return '$stop hasn\'t been pinned yet, so we can\'t show it on the map right now.';
  }

  @override
  String get transit_stop_pick_destination_title => 'Choose a destination';

  @override
  String transit_stop_pick_destination_body(String stop) {
    return '$stop covers a few different spots. Where would you like to go?';
  }

  @override
  String get action_cancel => 'Cancel';

  @override
  String get transit_swap_direction => 'Swap';

  @override
  String get widget_pin_button => 'Pin to Home Screen';

  @override
  String get widget_unpin_button => 'Unpin route';

  @override
  String get widget_pin_button_short => 'Widget';

  @override
  String get widget_unpin_button_short => 'Unpin';

  @override
  String get widget_pin_awaiting_button_short => 'Confirming…';

  @override
  String get widget_pin_awaiting_semantic_label =>
      'Confirming whether the widget was added to your Home Screen';

  @override
  String widget_pin_confirm_snackbar(String route) {
    return '$route pinned to your Home Screen';
  }

  @override
  String widget_pin_manual_snackbar(String route) {
    return '$route will show once you add the widget from your Home Screen\'s widget picker';
  }

  @override
  String get widget_unpin_confirm_snackbar => 'Removed from your Home Screen';

  @override
  String widget_updated_at_label(String time) {
    return 'Updated $time';
  }

  @override
  String get widget_empty_title => 'No route pinned';

  @override
  String get widget_empty_body =>
      'Open The Blue Pocket and pin a bus route to see it here.';

  @override
  String get widget_open_action => 'Open';

  @override
  String get widget_refresh_action => 'Refresh';

  @override
  String get widget_badge_paused => 'Paused';

  @override
  String get widget_badge_ended => 'Ended';

  @override
  String get widget_badge_no_service => 'No service';

  @override
  String get widget_now_short => 'Now';

  @override
  String get widget_stale_suffix => ' · May be outdated';

  @override
  String widget_duration_minutes(String min) {
    return '$min min';
  }

  @override
  String widget_duration_hours(String hr) {
    return '$hr hr';
  }

  @override
  String widget_duration_hours_minutes(String hr, String min) {
    return '$hr hr $min min';
  }

  @override
  String widget_arrive_eta_now(String time) {
    return '$time · Arriving now';
  }

  @override
  String widget_arrive_eta_in(String time, String duration) {
    return '$time · Arriving in $duration';
  }

  @override
  String widget_depart_eta_now(String time) {
    return '$time · Departing now';
  }

  @override
  String widget_depart_eta_in(String time, String duration) {
    return '$time · Departing in $duration';
  }

  @override
  String get hub_title => 'Student Hub';

  @override
  String get hub_secure_note =>
      'Opens securely within the app. Your login details are handled between you and UniMAP.';

  @override
  String get hub_section_academic => 'Academic & Utilities';

  @override
  String get hub_section_social => 'Official Social Media';

  @override
  String get hub_section_emergency => 'Emergency Contacts';

  @override
  String get hub_link_urlearn_title => 'URLearn';

  @override
  String get hub_link_urlearn_subtitle => 'UniMAP URLearn / LMS Portal';

  @override
  String get hub_link_osi_title => 'OSI Portal';

  @override
  String get hub_link_osi_subtitle => 'Online Student Information System';

  @override
  String get hub_link_course_reg_title => 'Course Registration';

  @override
  String get hub_link_course_reg_subtitle => 'Course registration for students';

  @override
  String get hub_link_course_prereg_title => 'Course Pre-Registration';

  @override
  String get hub_link_course_prereg_subtitle =>
      'Course pre-registration for students';

  @override
  String get hub_link_website_title => 'Official Website';

  @override
  String get hub_link_website_subtitle => 'News, events, and campus info';

  @override
  String get hub_link_calendar_title => 'Academic Calendar';

  @override
  String get hub_link_calendar_subtitle =>
      'Important Academic Dates and Schedules';

  @override
  String get hub_link_complaint_title => 'Complaints';

  @override
  String get hub_link_complaint_subtitle =>
      'Submit your complaints and suggestions';

  @override
  String get hub_link_library_title => 'Library Catalog';

  @override
  String get hub_link_library_subtitle =>
      'Check and manage your library account';

  @override
  String get hub_link_eaduan_title => 'e-Aduan (Hostel)';

  @override
  String get hub_link_eaduan_subtitle =>
      'Report damage in your residential college';

  @override
  String get hub_link_urpay_title => 'URPay';

  @override
  String get hub_link_urpay_subtitle => 'UniMAP\'s cashless payment portal';

  @override
  String get hub_link_national_title => 'National Emergency (999)';

  @override
  String get hub_link_national_subtitle =>
      'Ambulance, Police, and Fire & Rescue';

  @override
  String get hub_link_security_title => 'UniMAP Security (Bilik Gerakan)';

  @override
  String get hub_link_security_subtitle => 'Primary 24/7 campus security line';

  @override
  String get hub_link_health_title => 'UniMAP Health Centre (PKU)';

  @override
  String get hub_link_health_subtitle => 'Campus emergency medical response';

  @override
  String get hub_link_htf_title => 'Hospital Tuanku Fauziah (HTF)';

  @override
  String get hub_link_htf_subtitle => 'Main public hospital in Perlis';

  @override
  String hub_err_open(String title) {
    return 'Could not open $title.';
  }

  @override
  String hub_shortcut_add(String title) {
    return 'Add $title to Home Screen';
  }

  @override
  String hub_shortcut_added_state(String title) {
    return '$title is on your Home Screen';
  }

  @override
  String get hub_shortcut_awaiting => 'Waiting for your confirmation…';

  @override
  String hub_shortcut_added_snackbar(String title) {
    return '$title added to your Home Screen';
  }

  @override
  String hub_shortcut_already_snackbar(String title) {
    return '$title is already on your Home Screen. Press and hold its icon there to remove it.';
  }

  @override
  String get hub_shortcut_failed_snackbar =>
      'Couldn\'t add the shortcut. Your launcher may not support it.';

  @override
  String get hub_shortcut_disabled_message =>
      'This shortcut is no longer available. Update The Blue Pocket to get it back.';

  @override
  String get settings_widgets_header => 'Home Screen';

  @override
  String get settings_widgets_row => 'Widgets & Shortcuts';

  @override
  String get ws_title => 'Widgets & Shortcuts';

  @override
  String get ws_bus_header => 'Bus Timetable Widget';

  @override
  String get ws_bus_route_label => 'Route';

  @override
  String get ws_portals_header => 'Portal Shortcuts';

  @override
  String get ws_portals_unsupported =>
      'Your launcher doesn\'t let apps add shortcuts. Press and hold The Blue Pocket icon and drag a portal from the menu onto your Home Screen instead.';

  @override
  String get ws_portal_add => 'Add';

  @override
  String get ws_portal_added => 'Added';

  @override
  String get ws_quick_header => 'Quick Links Widget';

  @override
  String get ws_quick_links_widget_name => 'Quick Links';

  @override
  String get ws_howto_header => 'How to add a widget';

  @override
  String get ws_howto_1 => 'Press and hold an empty spot on your Home Screen.';

  @override
  String get ws_howto_2 => 'Tap the + button in the top corner.';

  @override
  String get ws_howto_3 => 'Search for \"The Blue Pocket\" and pick a widget.';

  @override
  String get ws_howto_4 => 'Tap Add Widget, then Done.';

  @override
  String get settings_hub_links_row => 'Customize Hub Links';

  @override
  String get hubcustom_title => 'Customize Hub Links';

  @override
  String get hubcustom_intro =>
      'Choose which portals appear in the Student Hub, and in what order.';

  @override
  String get hubcustom_tip =>
      'Press and hold a row to drag it, or use the arrow buttons.';

  @override
  String get hubcustom_min_one => 'At least one portal must stay visible.';

  @override
  String get hubcustom_reset => 'Reset to default';

  @override
  String get hubcustom_reset_snackbar => 'Hub links reset to default';

  @override
  String hubcustom_move_up(String title) {
    return 'Move $title up';
  }

  @override
  String hubcustom_move_down(String title) {
    return 'Move $title down';
  }

  @override
  String hubcustom_moved_announcement(
    String title,
    String position,
    String total,
  ) {
    return '$title moved to position $position of $total';
  }

  @override
  String get settings_title => 'Settings';

  @override
  String get settings_language_header => 'Language';

  @override
  String get settings_map_filters_header => 'Map Filters';

  @override
  String get settings_theme_header => 'Appearance';

  @override
  String get theme_system => 'System';

  @override
  String get theme_light => 'Light';

  @override
  String get theme_dark => 'Dark';

  @override
  String get settings_about_header => 'About';

  @override
  String get settings_about_app => 'About This App';

  @override
  String get settings_legal => 'Legal & Privacy';

  @override
  String get about_title => 'About';

  @override
  String about_version_label(String version) {
    return 'Version $version';
  }

  @override
  String get about_tagline => 'Your Campus Companion';

  @override
  String get about_description =>
      'The Blue Pocket brings campus maps, bus schedules, class timetables, and essential student services together in one place, making it easier for Universiti Malaysia Perlis (UniMAP) students to navigate campus life. No account or sign-up is needed, and there are no ads.';

  @override
  String get about_features_header => 'Features';

  @override
  String get about_feature_maps_title => 'Campus Maps';

  @override
  String get about_feature_maps_desc =>
      'Explore interactive maps of UniMAP campuses to get a better sense of where buildings and facilities are located.';

  @override
  String get about_feature_transit_title => 'Transit Schedules';

  @override
  String get about_feature_transit_desc =>
      'Check campus and hostel bus routes and departure times at a glance. Times follow the operators\' timetable and are not live tracking.';

  @override
  String get about_feature_timetable_title => 'Timetable & Reminders';

  @override
  String get about_feature_timetable_desc =>
      'View your group\'s class schedule, customise classes, get on-device reminders before class, and export or share your timetable.';

  @override
  String get about_feature_hub_title => 'Student Hub';

  @override
  String get about_feature_hub_desc =>
      'Access official UniMAP portals, the academic calendar, and support services without leaving the app.';

  @override
  String get about_feature_emergency_title => 'Emergency Contacts';

  @override
  String get about_feature_emergency_desc =>
      'Quickly reach campus security, health services, and national emergency lines when you need them.';

  @override
  String get about_feedback_label => 'Send Feedback';

  @override
  String about_email_launch_failed(String email) {
    return 'We couldn\'t open your email app. Please reach out to us directly at $email.';
  }

  @override
  String get about_feature_widgets_title => 'Widgets & Shortcuts';

  @override
  String get about_feature_widgets_desc =>
      'Pin your regular bus route to a home screen widget and, on Android, add one-tap shortcuts to the portals you use most.';

  @override
  String get about_independent_note =>
      'The Blue Pocket is an independent, student-developed app. It is not affiliated with, endorsed by, or an official application of UniMAP.';

  @override
  String get legal_licenses => 'Open-Source Licenses';

  @override
  String get legal_licenses_other => 'Other notices';

  @override
  String get about_email_copy => 'Copy';

  @override
  String get about_email_copied => 'Email address copied';

  @override
  String get about_version_copied => 'Version copied';

  @override
  String get legal_title => 'Legal & Terms';

  @override
  String get legal_hub_intro =>
      'Review our Privacy Policy and Terms of Service to understand how we protect your data and the terms that apply to your use of the app.';

  @override
  String get legal_privacy_policy => 'Privacy Policy';

  @override
  String get legal_terms => 'Terms of Service';

  @override
  String get poi_category_academic => 'Academic';

  @override
  String get poi_category_services => 'Services';

  @override
  String get poi_category_food => 'Food';

  @override
  String get poi_category_residential => 'Residential';

  @override
  String get poi_mon => 'Monday';

  @override
  String get poi_tue => 'Tuesday';

  @override
  String get poi_wed => 'Wednesday';

  @override
  String get poi_thu => 'Thursday';

  @override
  String get poi_fri => 'Friday';

  @override
  String get poi_sat => 'Saturday';

  @override
  String get poi_sun => 'Sunday';

  @override
  String get poi_desc_dine_in => 'Dine-in';

  @override
  String get poi_desc_takeaway => 'Takeaway';

  @override
  String get poi_desc_halal => 'Halal';

  @override
  String get poi_desc_aircon => 'Air Conditioned';

  @override
  String get lang_name_en => 'English';

  @override
  String get lang_name_ms => 'Malay';

  @override
  String get lang_name_ta => 'Tamil';

  @override
  String get lang_name_zh => 'Chinese (Simplified)';

  @override
  String get lang_name_zhHant => 'Chinese (Traditional)';

  @override
  String get settings_language_system => 'System default';

  @override
  String language_changed_announcement(String language) {
    return 'Language changed to $language';
  }

  @override
  String get onboarding_continue => 'Continue';

  @override
  String onboarding_step_of(String current, String total) {
    return 'Step $current of $total';
  }

  @override
  String get intro_skip => 'Skip';

  @override
  String get intro_next => 'Next';

  @override
  String get intro_get_started => 'Get started';

  @override
  String get intro_done => 'Done';

  @override
  String get intro_sample_tag => 'SAMPLE';

  @override
  String intro_sample_stop(String n) {
    return 'Stop $n';
  }

  @override
  String get intro1_title => 'Your campus, in your pocket';

  @override
  String get intro1_body =>
      'Find places on the campus map and keep your UniMAP links one tap away.';

  @override
  String get intro1_preview_label =>
      'Sample of the campus map and Student Hub links';

  @override
  String get intro2_title => 'Bus times at a glance';

  @override
  String get intro2_body =>
      'See upcoming buses for your route, and pin a route to a home-screen widget.';

  @override
  String get intro2_preview_label => 'Sample of a bus route with stops';

  @override
  String get intro_timetable_title => 'Your classes, on your terms';

  @override
  String get intro_timetable_body =>
      'Pick your group\'s timetable, edit or add classes, set class reminders, and export or share your schedule.';

  @override
  String get intro_timetable_preview_label =>
      'Sample of My Timetable with classes and reminders';

  @override
  String get intro3_title => 'Your data, your choice';

  @override
  String get intro3_point1 =>
      'No account is needed. Your settings, timetable edits, and reminders stay on this device.';

  @override
  String get intro3_point2 =>
      'The app asks for location permission only when you tap the button that centers the map on you. Once you allow it, the map shows your position while the app is open.';

  @override
  String get intro3_point3 =>
      'The map is loaded from Mapbox, which may receive device and network details such as your IP address.';

  @override
  String get intro3_point4 =>
      'Links and places open outside the app only when you choose to open them.';

  @override
  String get intro3_consent_given =>
      'You have accepted the current Terms of Service and Privacy Policy.';

  @override
  String get intro3_consent_pending =>
      'You have not accepted the current Terms of Service and Privacy Policy yet.';

  @override
  String get consent_updated_notice =>
      'We updated the Terms of Service and Privacy Policy. Please review and accept them to keep using the app.';

  @override
  String get consent_decline_hint =>
      'If you don\'t agree, you can\'t use the app. You can close it at any time.';

  @override
  String get legal_copy => 'Copy text';

  @override
  String get legal_copied => 'Copied to clipboard';

  @override
  String get legal_email_support => 'Email support';

  @override
  String legal_email_copied(String email) {
    return 'No mail app found. Address copied: $email';
  }

  @override
  String legal_last_updated(String date) {
    return 'Last Updated: $date';
  }

  @override
  String get settings_replay_intro => 'Replay intro';

  @override
  String get settings_data_header => 'Your data';

  @override
  String get settings_reset_data => 'Reset app data';

  @override
  String get reset_title => 'Reset app data?';

  @override
  String get reset_body =>
      'This erases the settings and choices saved on this device, including your language, theme, map filters, pinned bus route, timetable group and edits, class reminders and your acceptance of the Terms and Privacy Policy. You\'ll see the welcome and consent screens again. This can\'t be undone.';

  @override
  String get reset_confirm => 'Reset';

  @override
  String get reset_error => 'Couldn\'t reset the app data. Please try again.';

  @override
  String get timetable_title => 'My Timetable';

  @override
  String get timetable_setup_title => 'Set up your timetable';

  @override
  String get timetable_card_next => 'Next class';

  @override
  String get timetable_card_now => 'In progress';

  @override
  String get timetable_card_none => 'No classes coming up';

  @override
  String get timetable_today => 'Today';

  @override
  String get timetable_tomorrow => 'Tomorrow';

  @override
  String timetable_room(String room) {
    return 'Room $room';
  }

  @override
  String get timetable_no_classes_day => 'No classes on this day.';

  @override
  String get timetable_blank_empty_title => 'Your timetable is empty';

  @override
  String get timetable_blank_empty_body => 'Add your classes one at a time.';

  @override
  String get timetable_choose_group => 'Choose group';

  @override
  String get timetable_change_group => 'Change group';

  @override
  String get timetable_stale_title => 'Your timetable was updated';

  @override
  String get timetable_stale_body =>
      'Your saved group is not in the latest timetable. Please choose it again.';

  @override
  String get timetable_load_error => 'Couldn\'t load the timetable.';

  @override
  String get timetable_picker_semester => 'Choose semester';

  @override
  String get timetable_picker_programme => 'Choose programme';

  @override
  String get timetable_picker_group => 'Choose group';

  @override
  String get timetable_picker_search => 'Search programme code';

  @override
  String timetable_picker_groups_count(String count) {
    return 'Groups: $count';
  }

  @override
  String timetable_picker_group_summary(String count, String subjects) {
    return '$count classes · $subjects';
  }

  @override
  String get timetable_picker_preview => 'Are these your classes?';

  @override
  String get timetable_picker_confirm => 'Use this timetable';

  @override
  String get timetable_picker_no_results => 'No programme matches your search.';

  @override
  String get timetable_blank_title => 'Start blank';

  @override
  String get timetable_blank_desc =>
      'Not listed? Add your own classes without an official group.';

  @override
  String get timetable_kind_lecture => 'Lecture';

  @override
  String get timetable_kind_lab => 'Lab';

  @override
  String get timetable_kind_tutorial => 'Tutorial';

  @override
  String get timetable_kind_online => 'Online';

  @override
  String get reminders_title => 'Class reminders';

  @override
  String get reminders_switch => 'Remind me before class';

  @override
  String get reminders_lead_label => 'Minutes before class';

  @override
  String reminders_lead_a11y(String minutes) {
    return '$minutes minutes before class';
  }

  @override
  String get reminders_blocked =>
      'Notifications are blocked for this app. Allow them in your phone\'s settings to get reminders.';

  @override
  String get reminders_need_group => 'Choose your timetable group first.';

  @override
  String get settings_timetable_header => 'Timetable';

  @override
  String get reminder_channel_name => 'Class reminders';

  @override
  String get reminder_channel_desc =>
      'Reminders shortly before your classes start.';

  @override
  String reminder_body(String room, String time) {
    return 'Starts at $time · $room';
  }

  @override
  String reminder_body_no_room(String time) {
    return 'Starts at $time';
  }

  @override
  String get reminder_refresh_title => 'Keep your class reminders on';

  @override
  String get reminder_refresh_body => 'Open the app to refresh your reminders.';

  @override
  String get timetable_day_1 => 'Monday';

  @override
  String get timetable_day_short_1 => 'Mon';

  @override
  String get timetable_day_2 => 'Tuesday';

  @override
  String get timetable_day_short_2 => 'Tue';

  @override
  String get timetable_day_3 => 'Wednesday';

  @override
  String get timetable_day_short_3 => 'Wed';

  @override
  String get timetable_day_4 => 'Thursday';

  @override
  String get timetable_day_short_4 => 'Thu';

  @override
  String get timetable_day_5 => 'Friday';

  @override
  String get timetable_day_short_5 => 'Fri';

  @override
  String get timetable_day_6 => 'Saturday';

  @override
  String get timetable_day_short_6 => 'Sat';

  @override
  String get timetable_day_7 => 'Sunday';

  @override
  String get timetable_day_short_7 => 'Sun';

  @override
  String get common_retry => 'Retry';

  @override
  String get timetable_edit_title => 'Edit class';

  @override
  String get timetable_add_title => 'Add class';

  @override
  String get timetable_field_name => 'Subject';

  @override
  String get timetable_field_room => 'Room (optional)';

  @override
  String get timetable_field_day => 'Day';

  @override
  String get timetable_field_type => 'Type';

  @override
  String get timetable_field_start => 'Starts';

  @override
  String get timetable_field_end => 'Ends';

  @override
  String get timetable_kind_other => 'Other';

  @override
  String get timetable_save => 'Save';

  @override
  String get timetable_delete => 'Remove class';

  @override
  String get timetable_reset_class => 'Reset to official';

  @override
  String get timetable_reset_all => 'Reset all changes';

  @override
  String get timetable_reset_all_title => 'Reset all changes?';

  @override
  String get timetable_reset_all_body =>
      'Your edits, added classes and removed classes will go back to the official timetable.';

  @override
  String get timetable_error_name => 'Enter a subject name.';

  @override
  String get timetable_error_time =>
      'The end time must be after the start time.';

  @override
  String timetable_conflict(String subject, String time) {
    return 'Overlaps with $subject, $time.';
  }

  @override
  String get timetable_removed => 'Class removed';

  @override
  String get timetable_undo => 'Undo';

  @override
  String get timetable_edit_hint => 'Tap a class to edit it.';

  @override
  String get reminders_pause => 'Pause reminders';

  @override
  String reminders_paused_until(String date) {
    return 'Paused through $date';
  }

  @override
  String get reminders_resume => 'Resume reminders';

  @override
  String get reminders_help_title => 'Reminders not arriving?';

  @override
  String get reminders_help_body =>
      'Some phones delay or block notifications to save battery. Allow this app to run in the background and turn off battery optimisation for it in your phone\'s settings. Reminders are set for the next three weeks, so open the app now and then to keep them going.';

  @override
  String get reminders_diag_allowed => 'Notifications allowed';

  @override
  String get reminders_diag_scheduled => 'Reminders scheduled';

  @override
  String get reminders_diag_next => 'Next reminder';

  @override
  String get reminders_diag_data => 'Timetable data';

  @override
  String get common_yes => 'Yes';

  @override
  String get common_no => 'No';

  @override
  String timetable_orphans(String count) {
    return '$count of your changes no longer match the updated timetable and are not shown.';
  }

  @override
  String get timetable_orphans_discard => 'Discard';

  @override
  String timetable_drifted(String count) {
    return 'The official timetable has changed for $count of the classes you edited. Your version is still shown.';
  }

  @override
  String get timetable_drifted_keep => 'Keep mine';

  @override
  String get timetable_drifted_official => 'Use official';

  @override
  String get timetable_switch_title => 'Switch timetable?';

  @override
  String timetable_switch_body(String count) {
    return 'Your edits and removed classes for this timetable will be deleted ($count). This can\'t be undone.';
  }

  @override
  String get timetable_switch_confirm => 'Switch and delete';

  @override
  String get timetable_changes_title => 'My changes';

  @override
  String timetable_changes_entry(String count) {
    return 'My changes ($count)';
  }

  @override
  String get timetable_changes_empty =>
      'You haven\'t changed anything yet. Tap a class on your timetable to edit it.';

  @override
  String timetable_changes_edited(String count) {
    return 'Edited classes ($count)';
  }

  @override
  String timetable_changes_removed(String count) {
    return 'Removed classes ($count)';
  }

  @override
  String timetable_changes_added(String count) {
    return 'Classes you added ($count)';
  }

  @override
  String timetable_changes_official_value(String value) {
    return 'Official: $value';
  }

  @override
  String timetable_changes_yours_value(String value) {
    return 'Yours: $value';
  }

  @override
  String timetable_changes_compare(String field, String mine, String official) {
    return '$field: official $official, yours $mine';
  }

  @override
  String get timetable_changes_official_changed =>
      'The official class has changed since you edited it.';

  @override
  String get timetable_changes_restore => 'Restore';

  @override
  String get timetable_changes_room => 'Room';

  @override
  String get timetable_changes_time => 'Time';

  @override
  String get timetable_changes_no_room => 'No room';

  @override
  String timetable_changes_action_for(String action, String name) {
    return '$action: $name';
  }

  @override
  String get timetable_note_edited => 'Edited';

  @override
  String get timetable_note_added => 'Added by you';

  @override
  String get timetable_disclaimer =>
      'Based on the official timetable and subject to change. Check with your faculty or school for the latest.';

  @override
  String get reminders_exact_off =>
      'Reminders may arrive several minutes late. Allow \"Alarms & reminders\" for this app so they arrive on time.';

  @override
  String get reminders_exact_allow => 'Allow on-time reminders';

  @override
  String get reminders_diag_exact => 'Delivered on time';

  @override
  String get reminders_help_battery =>
      'On Samsung, Xiaomi, Oppo and similar phones, set this app\'s battery use to Unrestricted and remove it from any \"sleeping apps\" list. Names vary by phone.';

  @override
  String get ws_exact_note =>
      'The widget\'s countdown and next stop can lag by several minutes. Allow \"Alarms & reminders\" for this app to keep them on time.';

  @override
  String get ws_exact_allow => 'Allow on-time updates';

  @override
  String timetable_keep_toggle(String count) {
    return 'Keep my added classes ($count)';
  }

  @override
  String get timetable_keep_confirm => 'Switch';

  @override
  String get calendar_export_title => 'Add to calendar';

  @override
  String get calendar_export_failed =>
      'Couldn\'t add the timetable to your calendar.';

  @override
  String get timetable_more_options => 'More options';

  @override
  String get timetable_share_title => 'Share timetable';

  @override
  String get timetable_share_subject => 'My timetable';

  @override
  String get timetable_share_failed => 'Couldn\'t share the timetable.';

  @override
  String get timetable_import_title => 'Import timetable';

  @override
  String get timetable_import_confirm_title => 'Import this timetable?';

  @override
  String timetable_import_confirm_body(
    String added,
    String changes,
    String group,
    String semester,
  ) {
    return '$group · $semester\nChanges: $changes. Added classes: $added.';
  }

  @override
  String timetable_import_confirm_blank(String added) {
    return 'Your own timetable, no official group\nAdded classes: $added.';
  }

  @override
  String get timetable_import_replaces =>
      'This replaces your current timetable and any changes you made to it.';

  @override
  String get timetable_import_confirm => 'Import';

  @override
  String get timetable_import_done => 'Timetable imported.';

  @override
  String get timetable_import_not_a_timetable =>
      'That file isn\'t a Blue Pocket timetable.';

  @override
  String get timetable_import_newer =>
      'That timetable was made with a newer version of the app. Update the app and try again.';

  @override
  String get timetable_import_unknown_group =>
      'This app doesn\'t have that group\'s timetable. Update the app and try again.';

  @override
  String get timetable_import_too_big =>
      'That file is too large to be a timetable.';

  @override
  String get timetable_import_invalid =>
      'That timetable file is damaged or has values the app can\'t use.';

  @override
  String get timetable_import_read_failed => 'Couldn\'t import that file.';

  @override
  String get timetable_save_title => 'Save a copy';

  @override
  String get timetable_save_done => 'Timetable saved.';

  @override
  String get timetable_save_failed => 'Couldn\'t save the timetable.';

  @override
  String get timetable_share_send => 'Send to a friend';

  @override
  String get timetable_share_send_desc =>
      'Share the file in WhatsApp, Telegram or any app';

  @override
  String get calendar_export_desc =>
      'Add your classes to Google or Apple Calendar';

  @override
  String get timetable_save_desc => 'Keep the timetable file on this phone';

  @override
  String get timetable_import_desc => 'Use a file a friend sent you';

  @override
  String get reminders_menu_desc => 'Get a notification before each class';

  @override
  String get timetable_change_desc => 'Switch to another group\'s timetable';

  @override
  String get place_richiamo_coffee => 'Richiamo Coffee UniMAP';

  @override
  String get place_summer_cafe => 'Summer Cafe';

  @override
  String get place_he_and_she_coffee => 'He & She Coffee';

  @override
  String get about_feedback_prompt => 'Describe your issue here:';

  @override
  String get timetable_level_bachelor => 'Bachelor';

  @override
  String get timetable_level_diploma => 'Diploma';

  @override
  String timetable_semester_label(String level, String number) {
    return '$level, Semester $number';
  }
}
