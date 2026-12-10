import 'dart:async' show unawaited;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:the_blue_pocket/core/widgets/glass/glass_overlays.dart';
import 'package:the_blue_pocket/core/theme/theme_provider.dart';
import 'package:the_blue_pocket/features/consent/providers/consent_provider.dart';
import 'package:the_blue_pocket/features/hub/providers/hub_layout_provider.dart';
import 'package:the_blue_pocket/features/hub/providers/hub_secure_banner_provider.dart';
import 'package:the_blue_pocket/features/hub/providers/portal_shortcuts_provider.dart';
import 'package:the_blue_pocket/features/map/providers/map_view_mode_provider.dart';
import 'package:the_blue_pocket/features/onboarding/providers/intro_seen_provider.dart';
import 'package:the_blue_pocket/features/onboarding/providers/language_confirmed_provider.dart';
import 'package:the_blue_pocket/features/timetable/providers/reminder_providers.dart';
import 'package:the_blue_pocket/features/timetable/providers/timetable_overrides_provider.dart';
import 'package:the_blue_pocket/features/timetable/providers/timetable_providers.dart';
import 'package:the_blue_pocket/features/timetable/services/reminder_service.dart';
import 'package:the_blue_pocket/features/transit/providers/pinned_route_provider.dart';
import 'package:the_blue_pocket/features/transit/providers/transit_selection_provider.dart';
import 'package:the_blue_pocket/l10n/locale_provider.dart';
import 'package:the_blue_pocket/shared/campus/campus_provider.dart';
import 'package:the_blue_pocket/shared/campus/poi_filter_provider.dart';
import 'package:the_blue_pocket/shared/navigation/active_tab_provider.dart';

/// Erases everything the app has saved on this device and returns it to its
/// first-run state. Consent is cleared too, so the welcome and consent screens
/// appear again at once (the launch redirect watches the consent provider).
///
/// Returns false, having changed nothing the person can see, if storage could
/// not be cleared.
///
/// What it does not touch: widgets and shortcuts the person placed on their home
/// screen (the launcher owns those), the device's location permission, and
/// whatever Mapbox holds. The Privacy Policy says so.
Future<bool> resetAppData(ProviderContainer container) async {
  try {
    // First: stops the periodic widget refresh and, through widgetSyncProvider,
    // blanks the home-screen widget.
    await container.read(pinnedRouteProvider.notifier).unpin();
    await ReminderService.cancelAll();

    final prefs = await SharedPreferences.getInstance();
    if (!await prefs.clear()) return false;
  } catch (e, st) {
    debugPrint('Reset app data failed: $e\n$st');
    return false;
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
Future<bool?> confirmResetAppData(BuildContext context, Translate t) {
  return showGlassDialog<bool>(
    context: context,
    builder: (ctx) {
      final scheme = Theme.of(ctx).colorScheme;

      return Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              header: true,
              child: Text(
                t('reset_title'),
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurface,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              t('reset_body'),
              style: TextStyle(
                fontSize: 14,
                height: 1.4,
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(ctx).pop(false),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(48, 48),
                      foregroundColor: scheme.onSurface,
                      side: BorderSide(color: scheme.outline),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: Text(t('action_cancel')),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: () => Navigator.of(ctx).pop(true),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(48, 48),
                      backgroundColor: scheme.error,
                      foregroundColor: scheme.onError,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: Text(t('reset_confirm')),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    },
  );
}
