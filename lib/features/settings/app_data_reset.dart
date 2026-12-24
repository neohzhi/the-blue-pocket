import 'dart:async' show unawaited;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:the_blue_pocket/core/theme/theme_provider.dart';
import 'package:the_blue_pocket/core/widgets/glass/glass_overlays.dart';
import 'package:the_blue_pocket/features/consent/providers/consent_provider.dart';
import 'package:the_blue_pocket/features/hub/providers/hub_layout_provider.dart';
import 'package:the_blue_pocket/features/hub/providers/hub_secure_banner_provider.dart';
import 'package:the_blue_pocket/features/hub/providers/portal_shortcuts_provider.dart';
import 'package:the_blue_pocket/features/map/providers/map_view_mode_provider.dart';
import 'package:the_blue_pocket/features/onboarding/providers/intro_seen_provider.dart';
import 'package:the_blue_pocket/features/onboarding/providers/language_confirmed_provider.dart';
import 'package:the_blue_pocket/features/timetable/providers/incoming_file_provider.dart';
import 'package:the_blue_pocket/features/timetable/providers/reminder_providers.dart';
import 'package:the_blue_pocket/features/timetable/providers/timetable_overrides_provider.dart';
import 'package:the_blue_pocket/features/timetable/providers/timetable_providers.dart';
import 'package:the_blue_pocket/features/timetable/services/reminder_service.dart';
import 'package:the_blue_pocket/features/transit/providers/pinned_route_provider.dart';
import 'package:the_blue_pocket/features/transit/providers/transit_selection_provider.dart';
import 'package:the_blue_pocket/features/transit/services/bus_widget_service.dart';
import 'package:the_blue_pocket/features/widgets_shortcuts/services/quick_links_widget_service.dart';
import 'package:the_blue_pocket/l10n/locale_provider.dart';
import 'package:the_blue_pocket/shared/campus/campus_provider.dart';
import 'package:the_blue_pocket/shared/campus/poi_filter_provider.dart';
import 'package:the_blue_pocket/shared/navigation/active_tab_provider.dart';
import 'package:the_blue_pocket/shared/navigation/map_focus_provider.dart';
import 'package:the_blue_pocket/shared/navigation/widget_deeplink_provider.dart';

/// Erases everything the app has saved on this device and returns it to its
/// first-run state. Consent is cleared too, so the welcome and consent screens
/// appear again at once (the launch redirect watches the consent provider).
///
/// Clears persistent storage first so a failure leaves reminders, pinned
/// routes, and widgets intact. Returns false if storage could not be cleared.
///
/// What it does not touch: widgets and shortcuts the person placed on their home
/// screen (the launcher owns those), the device's location permission, and
/// whatever Mapbox holds. The Privacy Policy says so.
Future<bool> resetAppData(ProviderContainer container) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    if (!await prefs.clear()) return false;
  } catch (e, st) {
    debugPrint('Reset app data failed: $e\n$st');
    return false;
  }

  // Storage is already erased; best-effort cleanup of OS-side schedules and
  // widget caches follows so a plugin error cannot leave the app half-reset.
  try {
    await BusWidgetService.cancelPeriodicRefresh();
  } catch (e, st) {
    debugPrint('Cancel widget refresh after reset failed: $e\n$st');
  }
  try {
    await BusWidgetService.clear();
  } catch (e, st) {
    debugPrint('Clear bus widget after reset failed: $e\n$st');
  }
  try {
    await QuickLinksWidgetService.clear();
  } catch (e, st) {
    debugPrint('Clear quick links widget after reset failed: $e\n$st');
  }
  try {
    await ReminderService.cancelAll();
  } catch (e, st) {
    debugPrint('Cancel reminders after reset failed: $e\n$st');
  }

  // Each provider still holds the values that were just erased. Invalidating
  // returns it to its default, which matches the now-empty storage, and nothing
  // writes defaults back (providers only write when the person changes
  // something).
  container
    ..invalidate(themeProvider)
    ..invalidate(localeProvider)
    ..invalidate(campusProvider)
    ..invalidate(mapViewModeProvider)
    ..invalidate(poiFilterProvider)
    ..invalidate(languageConfirmedProvider)
    ..invalidate(introSeenProvider)
    ..invalidate(pinnedRouteProvider)
    ..invalidate(transitSelectionProvider)
    ..invalidate(hubLayoutProvider)
    ..invalidate(hubSecureBannerProvider)
    ..invalidate(portalShortcutsProvider)
    ..invalidate(timetableSelectionProvider)
    ..invalidate(timetableOverridesProvider)
    ..invalidate(reminderPrefsProvider)
    ..invalidate(activeTabProvider)
    ..invalidate(mapFocusProvider)
    ..invalidate(pendingWidgetRouteProvider)
    ..invalidate(incomingTimetableFileProvider)
    ..invalidate(timetableOpenRequestProvider)
    // Last: this is what brings the first-run screens back.
    ..invalidate(consentProvider);

  // Re-reads platform state the shortcuts provider normally loads at start-up
  // and republishes the app-icon shortcuts, whose saved signature was erased.
  try {
    final shortcuts = container.read(portalShortcutsProvider.notifier);
    await shortcuts.load();
    unawaited(shortcuts.syncDefinitions());
  } catch (e, st) {
    debugPrint('Shortcut refresh after reset failed: $e\n$st');
  }

  return true;
}

/// Asks for confirmation before [resetAppData]. True means "reset".
Future<bool?> confirmResetAppData(BuildContext context, Translate t) =>
    showGlassConfirmDialog(
      context,
      title: t('reset_title'),
      body: t('reset_body'),
      cancelLabel: t('action_cancel'),
      confirmLabel: t('reset_confirm'),
      destructive: true,
    );
