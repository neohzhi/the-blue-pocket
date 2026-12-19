import 'dart:async' show unawaited;
import 'dart:ui' show PlatformDispatcher;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';

import 'package:the_blue_pocket/app/app.dart';
import 'package:the_blue_pocket/app/config_error_app.dart';
import 'package:the_blue_pocket/app/platform_route_sink.dart';
import 'package:the_blue_pocket/core/config/app_info.dart';
import 'package:the_blue_pocket/core/theme/theme_provider.dart';
import 'package:the_blue_pocket/env/env.dart';
import 'package:the_blue_pocket/features/consent/providers/consent_provider.dart';
import 'package:the_blue_pocket/features/onboarding/providers/intro_seen_provider.dart';
import 'package:the_blue_pocket/features/onboarding/providers/language_confirmed_provider.dart';
import 'package:the_blue_pocket/features/hub/providers/hub_layout_provider.dart';
import 'package:the_blue_pocket/features/hub/providers/hub_secure_banner_provider.dart';
import 'package:the_blue_pocket/features/hub/providers/portal_shortcuts_provider.dart';
import 'package:the_blue_pocket/features/timetable/providers/incoming_file_provider.dart';
import 'package:the_blue_pocket/features/timetable/providers/reminder_providers.dart';
import 'package:the_blue_pocket/features/timetable/providers/timetable_overrides_provider.dart';
import 'package:the_blue_pocket/features/timetable/providers/timetable_providers.dart';
import 'package:the_blue_pocket/features/timetable/services/reminder_service.dart';
import 'package:the_blue_pocket/features/timetable/services/shared_timetable_channel.dart';
import 'package:the_blue_pocket/features/transit/providers/pinned_route_provider.dart';
import 'package:the_blue_pocket/features/transit/providers/transit_selection_provider.dart';
import 'package:the_blue_pocket/features/transit/services/bus_widget_service.dart';
import 'package:the_blue_pocket/l10n/app_language.dart';
import 'package:the_blue_pocket/l10n/app_translations.dart';
import 'package:the_blue_pocket/l10n/locale_provider.dart';
import 'package:the_blue_pocket/l10n/system_locale_observer.dart';
import 'package:the_blue_pocket/features/map/providers/map_view_mode_provider.dart';
import 'package:the_blue_pocket/shared/campus/campus_provider.dart';
import 'package:the_blue_pocket/shared/campus/poi_filter_provider.dart';

/// Initialises plugins and persisted state, then starts the app. Called from `main()`.
Future<void> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Registered first so it runs before the navigator's own handler.
  WidgetsBinding.instance.addObserver(PlatformRouteSink());

  // Logs uncaught errors. The place to attach a crash reporter (update the
  // privacy policy and Play Data safety form if you do).
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    debugPrint('FlutterError: ${details.exceptionAsString()}');
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    debugPrint('Uncaught error: $error\n$stack');
    return true;
  };

  // Every t() call reads these tables (assets/l10n/*.arb), so they load first.
  // Never throws: a failure is logged and strings fall back to English / raw keys.
  await ensureTranslationsLoaded();

  // A missing token is a build/config problem: show a readable screen rather
  // than a blank window in release.
  if (Env.mapboxAccessToken.isEmpty) {
    runApp(const ConfigErrorApp());
    return;
  }

  MapboxOptions.setAccessToken(Env.mapboxAccessToken);

  final container = ProviderContainer();

  Future<void> initBusWidget() async {
    try {
      await BusWidgetService.init();
    } catch (e, st) {
      debugPrint('BusWidgetService.init failed: $e\n$st');
    }
  }

  // Each load() handles its own storage errors, so one failure doesn't block
  // the others or app start.
  await Future.wait([
    initBusWidget(),
    ReminderService.init(
      onOpenTimetable: () =>
          container.read(timetableOpenRequestProvider.notifier).request(),
    ),
    SharedTimetableChannel.init(
      onFile: container.read(incomingTimetableFileProvider.notifier).offer,
    ),
    container.read(campusProvider.notifier).load(),
    container.read(mapViewModeProvider.notifier).load(),
    container.read(localeProvider.notifier).load(),
    container.read(poiFilterProvider.notifier).load(),
    container.read(themeProvider.notifier).load(),
    container.read(consentProvider.notifier).load(),
    container.read(languageConfirmedProvider.notifier).load(),
    container.read(introSeenProvider.notifier).load(),
    container.read(pinnedRouteProvider.notifier).load(),
    container.read(transitSelectionProvider.notifier).load(),
    container.read(portalShortcutsProvider.notifier).load(),
    container.read(hubLayoutProvider.notifier).load(),
    container.read(hubSecureBannerProvider.notifier).load(),
    container.read(timetableSelectionProvider.notifier).load(),
    container.read(timetableOverridesProvider.notifier).load(),
    container.read(reminderPrefsProvider.notifier).load(),
    AppInfo.load(),
  ]);

  // After load(), so the language already in use is the baseline it compares with.
  WidgetsBinding.instance.addObserver(
    SystemLocaleObserver(container.read(localeProvider.notifier).followSystem),
  );

  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const TheBluePocketApp(),
    ),
  );

  // Not needed to show the first frame, so it runs after it: initializes
  // background widget refresh, publishes the app icon's long-press portal
  // shortcuts, and refreshes pinned shortcut labels when the language changes.
  WidgetsBinding.instance.addPostFrameCallback((_) {
    unawaited(BusWidgetService.ensureWorkmanagerInitialized());
    container.listen<AppLanguage>(
      localeProvider,
      (previous, next) => unawaited(
        container.read(portalShortcutsProvider.notifier).syncDefinitions(),
      ),
      fireImmediately: true,
    );
  });
}
