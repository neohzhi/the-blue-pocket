import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import 'package:the_blue_pocket/core/storage/safe_prefs.dart';
import 'package:the_blue_pocket/features/timetable/data/timetable_models.dart';
import 'package:the_blue_pocket/features/timetable/reminder_planner.dart';
import 'package:the_blue_pocket/features/transit/data/route_models.dart';
import 'package:the_blue_pocket/l10n/locale_provider.dart';
import 'package:the_blue_pocket/shared/campus/time_provider.dart';

/// Schedules class reminders as local notifications on Android and iOS; every
/// call is a no-op elsewhere or before [init] succeeds.
class ReminderService {
  ReminderService._();

  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static const _channelId = 'class_reminders';
  static const _androidIcon = 'ic_stat_class';
  static const _signatureKey = 'timetable_reminder_signature';
  static const _horizonDays = 21;
  static const _androidBudget = 200;
  // iOS keeps 64 pending notifications; one is the refresh notice.
  static const _iosBudget = 56;

  static bool _ready = false;

  // Operations run one at a time so overlapping calls can't interleave their
  // cancel and schedule steps.
  static Future<void> _tail = Future.value();

  static Future<void> _serialized(Future<void> Function() action) {
    final run = _tail.then((_) => action());
    _tail = run.catchError((Object _) {});
    return run;
  }

  static bool get _supported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  /// Never asks for permission; that happens when the person turns reminders
  /// on.
  static Future<void> init() async {
    if (!_supported || _ready) return;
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
      );
      _ready = true;
    } catch (e, st) {
      debugPrint('Reminder setup failed: $e\n$st');
    }
  }

  static Future<bool> requestPermission() async {
    if (!_ready) return false;
    try {
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      if (android != null) {
        return await android.requestNotificationsPermission() ?? false;
      }
      final ios = _plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >();
      return await ios?.requestPermissions(alert: true, sound: true) ?? false;
    } catch (e, st) {
      debugPrint('Reminder permission request failed: $e\n$st');
      return false;
    }
  }

  /// Whether the system currently lets this app show notifications.
  static Future<bool> permissionGranted() async {
    if (!_ready) return false;
    try {
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      if (android != null) {
        return await android.areNotificationsEnabled() ?? false;
      }
      final ios = _plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >();
      return (await ios?.checkPermissions())?.isEnabled ?? false;
    } catch (e, st) {
      debugPrint('Reminder permission check failed: $e\n$st');
      return false;
    }
  }

  static Future<void> cancelAll() => _serialized(_cancelAll);

  static Future<void> _cancelAll() async {
    if (!_ready) return;
    try {
      await _plugin.cancelAllPendingNotifications();
    } catch (e, st) {
      debugPrint('Cancelling reminders failed: $e\n$st');
    }
    await withPrefs(
      'reminder signature',
      (prefs) async => prefs.remove(_signatureKey),
    );
  }

  /// Makes the pending notifications match the next [_horizonDays] days of
  /// [classes]. Skips the work when nothing about the plan has changed.
  static Future<void> sync({
    required List<ClassEntry> classes,
    required Duration lead,
    required DateTime campusNow,
    required Translate t,
  }) => _serialized(
    () => _sync(classes: classes, lead: lead, campusNow: campusNow, t: t),
  );

  static Future<void> _sync({
    required List<ClassEntry> classes,
    required Duration lead,
    required DateTime campusNow,
    required Translate t,
  }) async {
    if (!_ready) return;
    try {
      final plan = planReminders(
        classes: classes,
        campusNow: campusNow,
        lead: lead,
        horizonDays: _horizonDays,
        maxReminders: defaultTargetPlatform == TargetPlatform.iOS
            ? _iosBudget
            : _androidBudget,
      );
      if (plan.reminders.isEmpty) {
        await _cancelAll();
        return;
      }

      final signature = [
        for (final r in plan.reminders)
          '${r.id}@${r.fireAt.millisecondsSinceEpoch}',
        t('reminder_body'),
        t('reminder_body_no_room'),
        t('reminder_refresh_title'),
        t('reminder_channel_name'),
      ].join('|');
      final expected = plan.reminders.length + 1;
      final pending = await _plugin.pendingNotificationRequests();
      if (pending.length == expected && await _storedSignature() == signature) {
        return;
      }

      await _plugin.cancelAllPendingNotifications();
      final details = NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          t('reminder_channel_name'),
          channelDescription: t('reminder_channel_desc'),
          icon: _androidIcon,
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: const DarwinNotificationDetails(threadIdentifier: _channelId),
      );
      for (final r in plan.reminders) {
        final time = formatTimeOfDay12h(minutesToTimeOfDay(r.entry.start));
        final room = r.entry.room;
        await _schedule(
          id: r.id,
          at: r.fireAt,
          title: r.entry.name,
          body: room == null
              ? t('reminder_body_no_room', {'time': time})
              : t('reminder_body', {'time': time, 'room': room}),
          details: details,
        );
      }
      await _schedule(
        id: kRefreshNotificationId,
        at: plan.refreshAt!,
        title: t('reminder_refresh_title'),
        body: t('reminder_refresh_body'),
        details: details,
      );
      await withPrefs(
        'reminder signature',
        (prefs) => prefs.setString(_signatureKey, signature),
      );
    } catch (e, st) {
      debugPrint('Scheduling reminders failed: $e\n$st');
    }
  }

  /// [at] is campus wall-clock time held in a UTC-typed [DateTime].
  static Future<void> _schedule({
    required int id,
    required DateTime at,
    required String title,
    required String body,
    required NotificationDetails details,
  }) => _plugin.zonedSchedule(
    id: id,
    scheduledDate: tz.TZDateTime.from(at.subtract(kCampusUtcOffset), tz.UTC),
    notificationDetails: details,
    androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    title: title,
    body: body,
  );

  static Future<String?> _storedSignature() async {
    String? stored;
    await withPrefs(
      'reminder signature',
      (prefs) async => stored = prefs.getString(_signatureKey),
    );
    return stored;
  }
}
