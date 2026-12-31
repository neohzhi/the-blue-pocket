import 'dart:async' show Completer, unawaited;
import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:the_blue_pocket/app/app.dart';
import 'package:the_blue_pocket/app/config_error_app.dart';
import 'package:the_blue_pocket/app/platform_route_sink.dart';
import 'package:the_blue_pocket/core/config/app_info.dart';
import 'package:the_blue_pocket/core/theme/theme_provider.dart';
import 'package:the_blue_pocket/env/env.dart';
import 'package:the_blue_pocket/features/consent/providers/consent_provider.dart';
import 'package:the_blue_pocket/features/legal/legal_model.dart';
import 'package:the_blue_pocket/features/onboarding/providers/intro_seen_provider.dart';
import 'package:the_blue_pocket/features/onboarding/providers/language_confirmed_provider.dart';
import 'package:the_blue_pocket/features/hub/providers/hub_layout_provider.dart';
import 'package:the_blue_pocket/features/hub/providers/hub_secure_banner_provider.dart';
import 'package:the_blue_pocket/features/timetable/providers/incoming_file_provider.dart';
import 'package:the_blue_pocket/features/timetable/providers/reminder_providers.dart';
import 'package:the_blue_pocket/features/timetable/providers/timetable_overrides_provider.dart';
import 'package:the_blue_pocket/features/timetable/providers/timetable_providers.dart';
import 'package:the_blue_pocket/features/timetable/services/reminder_service.dart';
import 'package:the_blue_pocket/features/timetable/services/shared_timetable_channel.dart';
import 'package:the_blue_pocket/features/transit/providers/pinned_route_provider.dart';
import 'package:the_blue_pocket/features/transit/providers/transit_selection_provider.dart';
import 'package:the_blue_pocket/features/transit/services/bus_widget_service.dart';
import 'package:the_blue_pocket/l10n/locale_provider.dart';
import 'package:the_blue_pocket/l10n/system_locale_observer.dart';
import 'package:the_blue_pocket/features/map/providers/map_view_mode_provider.dart';
import 'package:the_blue_pocket/shared/campus/campus_provider.dart';
import 'package:the_blue_pocket/shared/campus/poi_filter_provider.dart';

/// Completes once deferred post-frame storage loads and service init finish.
/// Defaults to an already-completed future so widget tests that pump
/// [RootShell] directly without calling [bootstrap] never stall.
final deferredBootstrapReadyProvider = Provider<Future<void>>(
  (ref) => Future<void>.value(),
);

/// Initialises plugins and persisted state, then starts the app. Called from `main()`.
Future<void> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Registered first so it runs before the navigator's own handler.
  WidgetsBinding.instance.addObserver(PlatformRouteSink());

  // Logs uncaught errors. The place to attach a crash reporter (update the
  // privacy policy and Play Data safety form if you do).
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    if (kDebugMode) {
      debugPrint('FlutterError: ${details.exceptionAsString()}');
    }
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    if (kDebugMode) {
      debugPrint('Uncaught error: $error\n$stack');
      return true;
    }
    return false;
  };

  // A missing token is a build/config problem: show a readable screen rather
  // than a blank window in release.
  if (Env.mapboxAccessToken.isEmpty) {
    runApp(const ConfigErrorApp());
    return;
  }

  final deferredReady = Completer<void>();
  final container = ProviderContainer(
    overrides: [
      deferredBootstrapReadyProvider.overrideWithValue(deferredReady.future),
    ],
  );

  Future<void> initBusWidget() async {
    try {
      await BusWidgetService.init();
    } catch (e, st) {
      debugPrint('BusWidgetService.init failed: $e\n$st');
    }
  }

  Future<void> initAppDateFormatting() async {
    final activeTag = intlDateLocaleFor(container.read(localeProvider));
    final orderedTags = <String>[
      activeTag,
      for (final tag in kAppDateFormattingLocales)
        if (tag != activeTag) tag,
    ];
    for (final tag in orderedTags) {
      try {
        await initializeDateFormatting(tag);
      } catch (e, st) {
        debugPrint('initializeDateFormatting($tag) failed: $e\n$st');
      }
    }
  }

  // Only load state required for the first frame, launch routing, and initial
  // MapScreen tab before runApp(). Non-initial tab storage, intl date symbols
  // (scoped to the app's 5 locales), plugin init, and SharedTimetableChannel
  // run post-frame so cold start stays fast.
  await Future.wait([
    container.read(campusProvider.notifier).load(),
    container.read(mapViewModeProvider.notifier).load(),
    container.read(localeProvider.notifier).load(),
    container.read(poiFilterProvider.notifier).load(),
    container.read(themeProvider.notifier).load(),
    container.read(consentProvider.notifier).load(),
    container.read(languageConfirmedProvider.notifier).load(),
    container.read(introSeenProvider.notifier).load(),
  ]);

  // After load(), so the language already in use is the baseline it compares with.
  // Look up the notifier dynamically so resetAppData()'s invalidation never leaves
  // this observer calling a disposed instance.
  WidgetsBinding.instance.addObserver(
    SystemLocaleObserver(
      (locales) =>
          container.read(localeProvider.notifier).followSystem(locales),
    ),
  );

  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const TheBluePocketApp(),
    ),
  );

  // Initialize non-initial tab storage, scoped date formatting, and platform
  // channels after the first frame so cold start never stalls the splash screen.
  WidgetsBinding.instance.addPostFrameCallback((_) {
    unawaited(() async {
      try {
        await Future.wait([
          initAppDateFormatting(),
          initBusWidget(),
          ReminderService.init(
            onOpenTimetable: () =>
                container.read(timetableOpenRequestProvider.notifier).request(),
          ),
          container.read(pinnedRouteProvider.notifier).load(),
          container.read(transitSelectionProvider.notifier).load(),
          container.read(hubLayoutProvider.notifier).load(),
          container.read(hubSecureBannerProvider.notifier).load(),
          container.read(timetableSelectionProvider.notifier).load(),
          container.read(timetableOverridesProvider.notifier).load(),
          container.read(reminderPrefsProvider.notifier).load(),
          AppInfo.load(),
          SharedTimetableChannel.init(
            onFile: (bytes) => container
                .read(incomingTimetableFileProvider.notifier)
                .offer(bytes),
          ),
        ]);
      } finally {
        if (!deferredReady.isCompleted) deferredReady.complete();
      }
    }());
  });
}
