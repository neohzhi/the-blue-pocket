import 'dart:ui' show Locale, PlatformDispatcher;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart'
    as fm
    show DefaultMaterialLocalizations, MaterialLocalizations, TimeOfDay;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:timezone/timezone.dart' as tz;

import 'package:the_blue_pocket/core/storage/safe_prefs.dart';
import 'package:the_blue_pocket/features/timetable/data/timetable_models.dart';
import 'package:the_blue_pocket/features/timetable/reminder_planner.dart';
import 'package:the_blue_pocket/features/timetable/reminder_scheduler.dart';
import 'package:the_blue_pocket/l10n/app_language.dart';
import 'package:the_blue_pocket/shared/campus/time_format.dart';
import 'package:the_blue_pocket/shared/campus/time_provider.dart';

/// Carried by every reminder, so a tap can be told apart from other
/// notifications and opens the timetable.
const String kReminderPayload = 'timetable';

/// Class reminders as local notifications on Android and iOS. A thin adapter
/// over [ReminderScheduler], which holds the logic; every call is a no-op
/// elsewhere or before [init] succeeds, and none throws.
class ReminderService {
  ReminderService._();

  static final _PluginGateway _gateway = _PluginGateway();
  static final ReminderScheduler _scheduler = ReminderScheduler(
    _gateway,
    _PrefsSignatureStore(),
    now: () => DateTime.now().toUtc().add(kCampusUtcOffset),
  );

  /// How many days ahead reminders are scheduled.
  static const horizonDays = 21;
  static const _androidBudget = 200;
  // iOS keeps 64 pending notifications; one is the refresh notice.
  static const _iosBudget = 56;

  /// Never asks for permission; that happens when the person turns reminders
  /// on. [onOpenTimetable] runs when a reminder is tapped, including the tap
  /// that started the app.
  static Future<void> init({VoidCallback? onOpenTimetable}) =>
      _gateway.init(onOpenTimetable);

  static Future<bool> requestPermission() => _gateway.requestPermission();

  /// Whether the system currently lets this app show notifications.
  static Future<bool> permissionGranted() => _gateway.permissionGranted();

  /// Whether reminders will arrive at their time and not minutes late. Always
  /// true where the system needs nothing from the person for that.
  static Future<bool> exactTimingAllowed() => _gateway.canScheduleExact();

  /// Takes the person to the system's "Alarms & reminders" screen on Android
  /// 12+ and returns whether exact timing is now allowed.
  static Future<bool> requestExactTiming() => _gateway.requestExactTiming();

  /// Reminders waiting to fire, not counting the "reopen the app" notice.
  static Future<int> pendingReminderCount() async {
    if (!_gateway.ready) return 0;
    try {
      final ids = await _scheduler.pendingIds();
      return ids.where((id) => id != kRefreshNotificationId).length;
    } catch (e, st) {
      debugPrint('Counting reminders failed: $e\n$st');
      return 0;
    }
  }

  static Future<void> cancelAll() =>
      _run('Cancelling reminders', _scheduler.cancelAll);

  /// Updates the Android notification channel name/description if the channel
  /// already exists, so changing language while reminders are disabled or empty
  /// still updates Android Notification Settings without creating the channel.
  static Future<void> syncChannelLocale(Locale locale) =>
      _run('Updating reminder channel locale', () async {
        final l10n = lookupSafeAppLocalizations(locale);
        await _gateway.refreshChannelIfExists(
          channelName: l10n.reminder_channel_name,
          channelDescription: l10n.reminder_channel_desc,
        );
      });

  static Future<void> sync({
    required List<ClassEntry> classes,
    required Duration lead,
    required DateTime campusNow,
    required Locale locale,
    DateTime? pausedThrough,
    bool? alwaysUse24HourFormat,
  }) => _run('Scheduling reminders', () async {
    final texts = await buildTexts(
      locale,
      alwaysUse24HourFormat: alwaysUse24HourFormat,
    );
    await _scheduler.sync(
      classes: classes,
      lead: lead,
      campusNow: campusNow,
      pausedThrough: pausedThrough,
      horizonDays: horizonDays,
      maxReminders: defaultTargetPlatform == TargetPlatform.iOS
          ? _iosBudget
          : _androidBudget,
      texts: texts,
    );
  });

  /// Context-free localized copy resolved via `lookupSafeAppLocalizations` and
  /// `GlobalMaterialLocalizations` so reminder times follow the active locale
  /// and the device 12/24-hour clock setting.
  @visibleForTesting
  static Future<ReminderTexts> buildTexts(
    Locale locale, {
    bool? alwaysUse24HourFormat,
  }) async {
    final l10n = lookupSafeAppLocalizations(locale);
    final materialL10n = await _loadMaterialLocalizations(locale);
    final use24Hour =
        alwaysUse24HourFormat ??
        PlatformDispatcher.instance.alwaysUse24HourFormat;
    String formatTime(int minutes) {
      final t = minutesToTimeOfDay(minutes);
      return materialL10n.formatTimeOfDay(
        fm.TimeOfDay(hour: t.hour, minute: t.minute),
        alwaysUse24HourFormat: use24Hour,
      );
    }

    final clockSample = formatTime(13 * 60);
    return ReminderTexts(
      channelName: l10n.reminder_channel_name,
      channelDescription: l10n.reminder_channel_desc,
      refreshTitle: l10n.reminder_refresh_title,
      refreshBody: l10n.reminder_refresh_body,
      body: (c) {
        final time = formatTime(c.start);
        final room = c.room;
        return room == null
            ? l10n.reminder_body_no_room(time)
            : l10n.reminder_body(room, time);
      },
      fingerprint: [
        l10n.reminder_body('{room}', '{time}'),
        l10n.reminder_body_no_room('{time}'),
        l10n.reminder_refresh_title,
        l10n.reminder_refresh_body,
        l10n.reminder_channel_name,
        l10n.reminder_channel_desc,
        '24h:$use24Hour:$clockSample',
        // Reminders scheduled before they carried a payload are rebuilt once.
        'payload:$kReminderPayload',
      ].join('|'),
    );
  }

  static Future<fm.MaterialLocalizations> _loadMaterialLocalizations(
    Locale locale,
  ) async {
    if (GlobalMaterialLocalizations.delegate.isSupported(locale)) {
      return GlobalMaterialLocalizations.delegate.load(locale);
    }
    return const fm.DefaultMaterialLocalizations();
  }

  static Future<void> _run(String what, Future<void> Function() action) async {
    if (!_gateway.ready) return;
    try {
      await action();
    } catch (e, st) {
      debugPrint('$what failed: $e\n$st');
    }
  }
}

class _PrefsSignatureStore implements SignatureStore {
  static const _key = 'timetable_reminder_signature';

  @override
  Future<String?> read() async {
    String? stored;
    await withPrefs(
      'reminder signature',
      (prefs) async => stored = prefs.getString(_key),
    );
    return stored;
  }

  @override
  Future<void> write(String? signature) => withPrefs(
    'reminder signature',
    (prefs) async => signature == null
        ? prefs.remove(_key)
        : prefs.setString(_key, signature),
  );
}

class _PluginGateway implements NotificationGateway {
  static const _channelId = 'class_reminders';
  static const _androidIcon = 'ic_stat_class';

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool ready = false;

  static bool get _supported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  Future<void> init(VoidCallback? onOpenTimetable) async {
    if (!_supported || ready) return;
    try {
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings(_androidIcon),
          iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestSoundPermission: false,
            requestBadgePermission: false,
          ),
        ),
        onDidReceiveNotificationResponse: (response) {
          if (response.payload == kReminderPayload) onOpenTimetable?.call();
        },
      );
      ready = true;
    } catch (e, st) {
      debugPrint('Reminder setup failed: $e\n$st');
      return;
    }
    await _openIfLaunchedByReminder(onOpenTimetable);
  }

  /// The tap that started the app is not delivered to the callback above.
  Future<void> _openIfLaunchedByReminder(VoidCallback? onOpenTimetable) async {
    try {
      final launch = await _plugin.getNotificationAppLaunchDetails();
      if (launch?.didNotificationLaunchApp == true &&
          launch?.notificationResponse?.payload == kReminderPayload) {
        onOpenTimetable?.call();
      }
    } catch (e, st) {
      debugPrint('Reading the launch reminder failed: $e\n$st');
    }
  }

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  IOSFlutterLocalNotificationsPlugin? get _ios => _plugin
      .resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin
      >();

  Future<bool> requestPermission() async {
    if (!ready) return false;
    try {
      final android = _android;
      if (android != null) {
        return await android.requestNotificationsPermission() ?? false;
      }
      return await _ios?.requestPermissions(alert: true, sound: true) ?? false;
    } catch (e, st) {
      debugPrint('Reminder permission request failed: $e\n$st');
      return false;
    }
  }

  Future<bool> permissionGranted() async {
    if (!ready) return false;
    try {
      final android = _android;
      if (android != null) {
        return await android.areNotificationsEnabled() ?? false;
      }
      return (await _ios?.checkPermissions())?.isEnabled ?? false;
    } catch (e, st) {
      debugPrint('Reminder permission check failed: $e\n$st');
      return false;
    }
  }

  Future<bool> requestExactTiming() async {
    if (!ready) return false;
    try {
      final android = _android;
      if (android == null) return true;
      return await android.requestExactAlarmsPermission() ?? false;
    } catch (e, st) {
      debugPrint('Exact timing request failed: $e\n$st');
      return false;
    }
  }

  /// iOS delivers on time without being asked; elsewhere there is nothing to
  /// schedule, so nothing to be late.
  @override
  Future<bool> canScheduleExact() async {
    if (!ready) return false;
    try {
      final android = _android;
      if (android == null) return true;
      return await android.canScheduleExactNotifications() ?? false;
    } catch (e, st) {
      debugPrint('Exact timing check failed: $e\n$st');
      return false;
    }
  }

  @override
  Future<Set<int>> pendingIds() async => {
    for (final request in await _plugin.pendingNotificationRequests())
      request.id,
  };

  @override
  Future<void> cancel(int id) => _plugin.cancel(id: id);

  @override
  Future<void> cancelAll() => _plugin.cancelAllPendingNotifications();

  Future<void> refreshChannelIfExists({
    required String channelName,
    required String channelDescription,
  }) async {
    final android = _android;
    if (android == null) return;
    final channels = await android.getNotificationChannels();
    final exists = channels?.any((c) => c.id == _channelId) ?? false;
    if (!exists) return;
    await android.createNotificationChannel(
      AndroidNotificationChannel(
        _channelId,
        channelName,
        description: channelDescription,
        importance: Importance.high,
      ),
    );
  }

  @override
  Future<void> schedule({
    required int id,
    required DateTime at,
    required bool exact,
    required String title,
    required String body,
    required String channelName,
    required String channelDescription,
  }) => _plugin.zonedSchedule(
    id: id,
    // [at] is campus wall-clock time; shift it to the real instant.
    scheduledDate: tz.TZDateTime.from(at.subtract(kCampusUtcOffset), tz.UTC),
    notificationDetails: NotificationDetails(
      android: AndroidNotificationDetails(
        _channelId,
        channelName,
        channelDescription: channelDescription,
        icon: _androidIcon,
        importance: Importance.high,
        priority: Priority.high,
      ),
      iOS: const DarwinNotificationDetails(threadIdentifier: _channelId),
    ),
    androidScheduleMode: exact
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle,
    title: title,
    body: body,
    payload: kReminderPayload,
  );
}
