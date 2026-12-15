import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform;
import 'package:material_ui/material_ui.dart';
import 'package:home_widget/home_widget.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workmanager/workmanager.dart';

import 'package:the_blue_pocket/features/transit/data/route_registry.dart';
import 'package:the_blue_pocket/l10n/app_language.dart';
import 'package:the_blue_pocket/l10n/app_translations.dart';
import 'package:the_blue_pocket/l10n/locale_provider.dart';
import 'package:the_blue_pocket/shared/campus/time_provider.dart';

class BusWidgetService {
  BusWidgetService._();

  static const String _androidProviderName = 'BusWidgetProvider';

  static const String _qualifiedAndroidProviderName =
      'com.thebluepocket.app.BusWidgetProvider';

  static const String _iOSWidgetName = 'BusWidget';

  static const String _iOSAppGroupId = 'group.my.unimap.the_blue_pocket.widget';

  static const String prefsRouteIdKey = 'unimap_pinned_route_id';
  static const String prefsLanguageKey = 'unimap_app_language';

  /// True once a placed widget has been seen for the current pin.
  static const String prefsPlacedSeenKey = 'unimap_widget_placed_seen';

  /// Epoch ms of the last pin, for the placement grace period below.
  static const String prefsPinnedAtKey = 'unimap_widget_pinned_at';

  /// How long a pin made without a widget (iOS, launchers that cannot place
  /// one) is kept while the user adds the widget by hand.
  static const Duration pendingPlacementGrace = Duration(hours: 24);

  static Future<void> markPinned(DateTime now) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(prefsPinnedAtKey, now.millisecondsSinceEpoch);
    } catch (_) {}
  }

  static Future<void> markPlaced() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(prefsPlacedSeenKey, true);
    } catch (_) {}
  }

  static Future<void> clearPlacementRecord() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(prefsPlacedSeenKey);
      await prefs.remove(prefsPinnedAtKey);
    } catch (_) {}
  }

  /// Whether a pin with no widget on screen should be dropped. A widget seen
  /// before and since removed drops the pin at once. A pin that has never had
  /// a widget is kept for [pendingPlacementGrace]. Pins saved before this
  /// record existed have no timestamp and keep the old behaviour.
  static Future<bool> shouldDropPin({DateTime? now}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (prefs.getBool(prefsPlacedSeenKey) ?? false) return true;
      final at = prefs.getInt(prefsPinnedAtKey);
      if (at == null) return true;
      final age = (now ?? DateTime.now()).millisecondsSinceEpoch - at;
      return age > pendingPlacementGrace.inMilliseconds;
    } catch (_) {
      return false;
    }
  }

  static bool _initialized = false;
  static Future<void>? _workmanagerInitFuture;

  /// Initializes Workmanager once, deduplicating concurrent callers so
  /// post-frame startup and early pin/resume actions cannot race.
  static Future<void> ensureWorkmanagerInitialized() =>
      _workmanagerInitFuture ??= Workmanager()
          .initialize(widgetRefreshCallbackDispatcher)
          .catchError((Object e, StackTrace st) {
            _workmanagerInitFuture = null;
            debugPrint('Workmanager().initialize failed: $e\n$st');
          });

  static Future<void> init() async {
    if (_initialized) return;

    await HomeWidget.setAppGroupId(_iOSAppGroupId);

    try {
      await HomeWidget.registerInteractivityCallback(
        busWidgetBackgroundCallback,
      );
    } catch (e, st) {
      debugPrint(
        'BusWidgetService.init: registerInteractivityCallback failed: $e\n$st',
      );
    }

    _initialized = true;
  }

  static Future<bool> requestPin() async {
    try {
      final supported = await HomeWidget.isRequestPinWidgetSupported() ?? false;
      if (!supported) return false;

      await HomeWidget.requestPinWidget(
        name: _androidProviderName,
        androidName: _androidProviderName,
        qualifiedAndroidName: _qualifiedAndroidProviderName,
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Checks whether a widget instance is currently placed. Returns `true`
  /// when that can't be determined, so a failed query never unpins.
  static Future<bool> hasPlacedWidget() async {
    try {
      final widgets = await HomeWidget.getInstalledWidgets();
      return widgets.any((w) {
        if (defaultTargetPlatform == TargetPlatform.iOS) {
          return w.iOSKind == _iOSWidgetName;
        }
        return w.androidClassName?.contains(_androidProviderName) ?? false;
      });
    } catch (e, st) {
      // Unknown state: reporting "not placed" would silently drop the user's
      // pin.
      debugPrint('hasPlacedWidget failed: $e\n$st');
      return true;
    }
  }

  static const String _scheduleVersionKey = 'unimap_widget_refresh_schedule';

  /// Bumped whenever the periodic refresh cadence changes, so installs that
  /// registered an older (more frequent) task get re-registered.
  static const int _scheduleVersion = 1;

  /// Registers the periodic background widget refresh. The native widget
  /// already has the day's departures and repaints every minute, so this only
  /// needs to run a few times a day. Keeping it infrequent avoids repeated
  /// background Flutter engine starts (battery drain, flagged by Android
  /// vitals).
  static Future<void> schedulePeriodicRefresh() async {
    try {
      await ensureWorkmanagerInitialized();
      final prefs = await SharedPreferences.getInstance();
      if (prefs.getInt(_scheduleVersionKey) != _scheduleVersion) {
        // `ExistingPeriodicWorkPolicy.keep` would otherwise preserve the
        // old 15-minute task on devices that already registered it.
        await Workmanager().cancelByUniqueName(_periodicRefreshUniqueName);
        await prefs.setInt(_scheduleVersionKey, _scheduleVersion);
      }

      await Workmanager().registerPeriodicTask(
        _periodicRefreshUniqueName,
        _periodicRefreshTaskName,
        frequency: const Duration(hours: 6),
        existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
        constraints: Constraints(networkType: NetworkType.notRequired),
      );
    } catch (e, st) {
      debugPrint('schedulePeriodicRefresh failed: $e\n$st');
    }
  }

  static Future<void> cancelPeriodicRefresh() async {
    try {
      await ensureWorkmanagerInitialized();
      await Workmanager().cancelByUniqueName(_periodicRefreshUniqueName);
    } catch (_) {}
  }

  // ---------------------------------------------------------------------------
  // Snapshot keys shared with widget/BusWidgetKeys.kt. Every route is written
  // the same way: the day's departures plus the stop list.
  // The native side derives the live state (next stop, following stops) from
  // them, so the widget keeps counting down without the Flutter engine.
  // ---------------------------------------------------------------------------
  static const kHasPin = 'widget_has_pin';
  static const kRouteId = 'widget_route_id';
  static const kRouteName = 'widget_route_name';
  static const kBadgeLabel = 'widget_badge_label';
  static const kBadgeTone = 'widget_badge_tone';
  static const kStatusMessage = 'widget_status_message';
  static const kServiceActive = 'widget_service_active';
  static const kUpdatedAt = 'widget_updated_at';
  static const kEmptyTitle = 'widget_empty_title';
  static const kEmptyBody = 'widget_empty_body';
  static const kOpenLabel = 'widget_open_label';
  static const kRefreshLabel = 'widget_refresh_label';

  /// Numeric timestamp used by native freshness checks.
  static const kLastRefreshEpoch = 'widget_last_refresh_epoch_ms';

  /// Marks an in-progress multi-key widget write.
  static const kWriteInProgress = 'widget_write_in_progress';

  static const String _periodicRefreshUniqueName =
      'com.thebluepocket.app.widget_periodic_refresh';
  static const String _periodicRefreshTaskName = 'widgetPeriodicRefresh';

  /// Today's departures as comma-separated epoch milliseconds.
  static const kDeparturesRaw = 'widget_departures_raw';

  /// Encoded stops (`offsetMinutes<US>name` records joined by `<RS>`).
  static const kStopsRaw = 'widget_stops_raw';

  static const kNextBusBadgeLabel = 'widget_next_bus_badge_label';
  static const kCurrentBusBadgeLabel = 'widget_current_bus_badge_label';

  /// Label of the bus after the one the card is about ("Following Bus").
  static const kFollowingBusLabel = 'widget_following_bus_label';

  /// Caption in front of the headline stop: "Next Stop", or "Departing from"
  /// when the headline stop is where the bus starts.
  static const kNextStopLabel = 'widget_next_stop_label';
  static const kDepartingFromLabel = 'widget_departing_from_label';

  /// "{time} · Arriving in {duration}" for stops, "Departing" for the first.
  static const kArriveEtaNowTemplate = 'widget_arrive_eta_now_template';
  static const kArriveEtaInTemplate = 'widget_arrive_eta_in_template';
  static const kDepartEtaNowTemplate = 'widget_depart_eta_now_template';
  static const kDepartEtaInTemplate = 'widget_depart_eta_in_template';

  static const kFridayBreakStartEpoch = 'widget_friday_break_start_epoch_ms';
  static const kFridayBreakEndEpoch = 'widget_friday_break_end_epoch_ms';
  static const kFridayBreakMessage = 'widget_friday_break_message';
  static const kServiceStartsMessage = 'widget_service_starts_message';
  static const kServiceEndedMessage = 'widget_service_ended_message';

  static const kBadgePaused = 'widget_badge_paused';
  static const kBadgeEnded = 'widget_badge_ended';
  static const kBadgeNoService = 'widget_badge_no_service';

  static const kDurationMinutesTemplate = 'widget_duration_minutes_template';
  static const kDurationHoursTemplate = 'widget_duration_hours_template';
  static const kDurationHoursMinutesTemplate =
      'widget_duration_hours_minutes_template';

  static Future<void> _pending = Future<void>.value();

  /// Runs widget writes one at a time. Snapshots are multi-key writes guarded
  /// by [kWriteInProgress]; overlapping ones could clear that flag while
  /// another write is still running.
  static Future<void> _enqueue(Future<void> Function() job) {
    final run = _pending.then((_) => job());
    _pending = run.catchError((_) {});
    return run;
  }

  static Future<void> pushSnapshot({
    required RouteDefinition route,
    required DateTime now,
    required Translate t,
  }) async {
    try {
      await _enqueue(() => _pushSnapshot(route: route, now: now, t: t));
    } catch (e, st) {
      debugPrint('BusWidgetService.pushSnapshot failed: $e\n$st');
    }
  }

  static Future<void> _pushSnapshot({
    required RouteDefinition route,
    required DateTime now,
    required Translate t,
  }) async {
    // [now] is the device's real clock. Timetables, weekdays and the Jumaat
    // break are all campus (UTC+8) wall-clock concepts, so decide them on
    // campus time and only convert back to real instants for the native side.
    final campusNow = toCampusTime(now);
    final timeOfDayNow = TimeOfDay.fromDateTime(campusNow);
    final schedule = route.getSchedule(campusNow);
    final (lastBus, nextBus) = bracketingDepartures(schedule, timeOfDayNow);

    final isPaused =
        route.hasFridayBreak &&
        campusNow.weekday == DateTime.friday &&
        isDuringJumaatBreak(timeOfDayNow);

    // A bus that has left but not yet reached its last stop is still "live".
    final lastBusRunning =
        lastBus != null &&
        !hasRouteStopPassed(
          lastBus,
          finalStopOffset(route.stops),
          timeOfDayNow,
        );

    // Fallback text for the header. The native side recomputes the live state
    // every tick from the departures and stops below; this only covers the
    // moments before it has rendered.
    String badgeLabel;
    String badgeTone;
    String statusMessage = '';

    if (isPaused) {
      badgeLabel = t('widget_badge_paused');
      badgeTone = 'alert';
      statusMessage = t('transit_notice_friday_on', {
        'break_time': formatJumaatBreakWindow(),
      });
    } else if (schedule.isEmpty) {
      // The pill is a short label; the full sentence belongs in the message
      // only. Putting the sentence in both repeated it and, being unbounded,
      // squeezed the route name out of the header.
      badgeLabel = t('widget_badge_no_service');
      badgeTone = 'muted';
      statusMessage = t('transit_no_services');
    } else if (lastBusRunning) {
      badgeLabel = t('transit_current_bus');
      badgeTone = 'secondary';
    } else if (nextBus != null) {
      badgeLabel = t('transit_next_bus');
      badgeTone = 'primary';
      if (lastBus == null) {
        statusMessage = t('transit_service_starts', {
          'time': formatTimeOfDay12h(nextBus),
        });
      }
    } else {
      badgeLabel = t('widget_badge_ended');
      badgeTone = 'muted';
      statusMessage = t('transit_service_ended', {
        'time': formatTimeOfDay12h(lastBus ?? schedule.last),
      });
    }

    // Drives the native tick cadence: per-minute while a bus is running or
    // upcoming, backed off otherwise.
    final serviceActive =
        !isPaused && schedule.isNotEmpty && (lastBusRunning || nextBus != null);

    final departuresRaw = schedule
        .map(
          (dep) => campusWallClockToInstant(
            campusNow,
            dep.hour,
            dep.minute,
          ).millisecondsSinceEpoch.toString(),
        )
        .join(',');

    final stopsRaw = route.stops
        .map((s) => '${s.offsetMinutes}\u001F${t(s.nameKey)}')
        .join('\u001E');

    var fridayBreakStartEpoch = '';
    var fridayBreakEndEpoch = '';
    var fridayBreakMessage = '';
    if (route.hasFridayBreak && campusNow.weekday == DateTime.friday) {
      fridayBreakStartEpoch = campusWallClockToInstant(
        campusNow,
        0,
        jumaatBreakStartMin,
      ).millisecondsSinceEpoch.toString();
      fridayBreakEndEpoch = campusWallClockToInstant(
        campusNow,
        0,
        jumaatBreakEndMin,
      ).millisecondsSinceEpoch.toString();
      fridayBreakMessage = t('transit_notice_friday_on', {
        'break_time': formatJumaatBreakWindow(),
      });
    }

    final serviceStartsMessage = schedule.isNotEmpty
        ? t('transit_service_starts', {
            'time': formatTimeOfDay12h(schedule.first),
          })
        : '';
    final serviceEndedMessage = schedule.isNotEmpty
        ? t('transit_service_ended', {
            'time': formatTimeOfDay12h(schedule.last),
          })
        : '';

    final values = <String, String>{
      kHasPin: 'true',
      kRouteId: route.id,
      kRouteName: t(route.nameKey),
      kBadgeLabel: badgeLabel,
      kBadgeTone: badgeTone,
      kStatusMessage: statusMessage,
      kServiceActive: serviceActive.toString(),
      kUpdatedAt: t('widget_updated_at_label', {
        'time': formatTimeOfDay12h(TimeOfDay.fromDateTime(now)),
      }),
      kLastRefreshEpoch: now.millisecondsSinceEpoch.toString(),
      kOpenLabel: t('widget_open_action'),
      kRefreshLabel: t('widget_refresh_action'),
      kDeparturesRaw: departuresRaw,
      kStopsRaw: stopsRaw,
      kCurrentBusBadgeLabel: t('transit_current_bus'),
      kNextBusBadgeLabel: t('transit_next_bus'),
      kFollowingBusLabel: t('widget_following_bus'),
      kNextStopLabel: t('widget_next_stop'),
      kDepartingFromLabel: t('widget_departing_from'),
      kFridayBreakStartEpoch: fridayBreakStartEpoch,
      kFridayBreakEndEpoch: fridayBreakEndEpoch,
      kFridayBreakMessage: fridayBreakMessage,
      kServiceStartsMessage: serviceStartsMessage,
      kServiceEndedMessage: serviceEndedMessage,
      kBadgePaused: t('widget_badge_paused'),
      kBadgeEnded: t('widget_badge_ended'),
      kBadgeNoService: t('widget_badge_no_service'),
      kArriveEtaNowTemplate: t('widget_arrive_eta_now'),
      kArriveEtaInTemplate: t('widget_arrive_eta_in'),
      kDepartEtaNowTemplate: t('widget_depart_eta_now'),
      kDepartEtaInTemplate: t('widget_depart_eta_in'),
      kDurationMinutesTemplate: t('widget_duration_minutes'),
      kDurationHoursTemplate: t('widget_duration_hours'),
      kDurationHoursMinutesTemplate: t('widget_duration_hours_minutes'),
    };

    // Prevent native rendering while the snapshot is being written.
    await HomeWidget.saveWidgetData<String>(
      kWriteInProgress,
      now.millisecondsSinceEpoch.toString(),
    );

    try {
      await Future.wait([
        for (final entry in values.entries)
          HomeWidget.saveWidgetData<String>(entry.key, entry.value),
      ]);
    } finally {
      await HomeWidget.saveWidgetData<String>(kWriteInProgress, '');
    }

    await _requestNativeUpdate();
  }

  static Future<void> clear({Translate? t}) async {
    try {
      await _enqueue(() => _clear(t: t));
    } catch (e, st) {
      debugPrint('BusWidgetService.clear failed: $e\n$st');
    }
  }

  static Future<void> _clear({Translate? t}) async {
    String tr(String key) => t?.call(key) ?? translateKey(AppLanguage.en, key);

    await HomeWidget.saveWidgetData<String>(
      kWriteInProgress,
      DateTime.now().millisecondsSinceEpoch.toString(),
    );

    try {
      await Future.wait([
        HomeWidget.saveWidgetData<String>(kHasPin, 'false'),
        // Nothing pinned: stop the native minute tick.
        HomeWidget.saveWidgetData<String>(kServiceActive, 'false'),
        HomeWidget.saveWidgetData<String>(kRouteId, ''),
        HomeWidget.saveWidgetData<String>(
          kEmptyTitle,
          tr('widget_empty_title'),
        ),
        HomeWidget.saveWidgetData<String>(kEmptyBody, tr('widget_empty_body')),
      ]);
    } finally {
      await HomeWidget.saveWidgetData<String>(kWriteInProgress, '');
    }

    await _requestNativeUpdate();
  }

  static Future<void> _requestNativeUpdate() async {
    await HomeWidget.updateWidget(
      name: _androidProviderName,
      androidName: _androidProviderName,
      qualifiedAndroidName: _qualifiedAndroidProviderName,
      iOSName: _iOSWidgetName,
    );
  }

  /// Recomputes the widget from persistent storage.
  ///
  /// Used by headless callbacks and does not depend on Riverpod or UI state.
  static Future<void> refreshFromStorage() async {
    // Headless callbacks start with empty translation tables; the first call in
    // this engine loads them from assets/l10n, later calls are free.
    await ensureTranslationsLoaded();

    final prefs = await SharedPreferences.getInstance();

    // This runs in a headless isolate whose SharedPreferences instance caches
    // values from when it was first created. If that engine is still alive
    // after the user re-pins in the app, the cache holds the previous route,
    // so a manual refresh would repaint the old route. Always re-read from
    // disk so the pin written by the app isolate is what gets rendered.
    await prefs.reload();

    final routeId = prefs.getString(prefsRouteIdKey);

    final route = routeId == null
        ? null
        : allRoutes.where((r) => r.id == routeId).firstOrNull;

    if (route == null) {
      await _enqueue(_clear);
      return;
    }

    final languageName = prefs.getString(prefsLanguageKey);

    final language = AppLanguage.values.firstWhere(
      (l) => l.name == languageName,
      orElse: () => AppLanguage.en,
    );

    String t(String key, [Map<String, String>? params]) =>
        translateKey(language, key, params);

    await _enqueue(
      () => _pushSnapshot(route: route, now: DateTime.now(), t: t),
    );
  }
}

/// Handles manual and native-triggered widget refreshes.
@pragma('vm:entry-point')
Future<void> busWidgetBackgroundCallback(Uri? uri) async {
  if (uri == null || uri.host != 'refreshwidget') return;

  try {
    await BusWidgetService.refreshFromStorage();
  } catch (e, st) {
    debugPrint('busWidgetBackgroundCallback failed: $e\n$st');
  }
}

/// WorkManager entry point for periodic widget refreshes.
@pragma('vm:entry-point')
void widgetRefreshCallbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    try {
      await BusWidgetService.refreshFromStorage();
      return true;
    } catch (e, st) {
      debugPrint('widgetRefreshCallbackDispatcher failed: $e\n$st');
      return false;
    }
  });
}
