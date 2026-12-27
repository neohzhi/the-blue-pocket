import 'dart:convert';

import 'package:the_blue_pocket/features/timetable/data/timetable_models.dart';
import 'package:the_blue_pocket/features/timetable/reminder_planner.dart';

/// The platform side of reminders, implemented over the notifications plugin.
abstract interface class NotificationGateway {
  Future<Set<int>> pendingIds();

  Future<void> cancel(int id);

  Future<void> cancelAll();

  /// Whether a notification can be made to fire at its exact time. On Android
  /// that needs the person's "Alarms & reminders" access; without it the
  /// system may deliver minutes late.
  Future<bool> canScheduleExact();

  /// [at] is campus wall-clock time held in a UTC-typed [DateTime]. [exact]
  /// asks for delivery at [at] rather than roughly then.
  Future<void> schedule({
    required int id,
    required DateTime at,
    required bool exact,
    required String title,
    required String body,
    required String channelName,
    required String channelDescription,
  });
}

/// Remembers which plan was last scheduled.
abstract interface class SignatureStore {
  Future<String?> read();

  Future<void> write(String? signature);
}

/// The words reminders use, already in the person's language.
class ReminderTexts {
  final String channelName;
  final String channelDescription;
  final String refreshTitle;
  final String refreshBody;
  final String Function(ClassEntry) body;

  /// Changes whenever any of the other texts would, so a new language
  /// replaces notifications that are already scheduled.
  final String fingerprint;

  const ReminderTexts({
    required this.channelName,
    required this.channelDescription,
    required this.refreshTitle,
    required this.refreshBody,
    required this.body,
    required this.fingerprint,
  });
}

class _DesiredNotification {
  final int id;
  final DateTime at;
  final String title;
  final String body;
  final String fingerprint;

  const _DesiredNotification({
    required this.id,
    required this.at,
    required this.title,
    required this.body,
    required this.fingerprint,
  });
}

/// Keeps the scheduled notifications in step with the planned ones. Calls run
/// one at a time so overlapping ones can't interleave their cancel and
/// schedule steps; one failing doesn't stop the next.
class ReminderScheduler {
  static const int _signatureVersion = 2;

  final NotificationGateway _gateway;
  final SignatureStore _store;
  final DateTime Function()? _now;
  Future<void> _tail = Future.value();
  int _syncTickets = 0;

  ReminderScheduler(this._gateway, this._store, {DateTime Function()? now})
    : _now = now; // ignore: prefer_initializing_formals

  Future<void> cancelAll() {
    ++_syncTickets;
    return _serialized(_cancelAll);
  }

  /// The ids waiting to fire, read between scheduling runs, never during one.
  Future<Set<int>> pendingIds() => _serialized(_gateway.pendingIds);

  /// Replaces what is scheduled with the plan for [classes]; does nothing when
  /// the plan and the pending notifications already agree. A call still
  /// queued when a newer one arrives is dropped: the newer one carries the
  /// latest settings, and running both would cancel and schedule twice.
  Future<void> sync({
    required List<ClassEntry> classes,
    required Duration lead,
    required DateTime campusNow,
    required int horizonDays,
    required int maxReminders,
    required ReminderTexts texts,
    DateTime? pausedThrough,
  }) {
    final ticket = ++_syncTickets;
    return _serialized(() async {
      if (ticket != _syncTickets) return;
      final effectiveNow = _now?.call() ?? campusNow;
      final plan = planReminders(
        classes: classes,
        campusNow: effectiveNow,
        lead: lead,
        horizonDays: horizonDays,
        maxReminders: maxReminders,
        pausedThrough: pausedThrough,
      );
      final refreshAt = plan.refreshAt;
      if (plan.reminders.isEmpty && refreshAt == null) return _cancelAll();

      // Part of every fingerprint: reminders set without exact timing must be
      // set again once it is allowed, and the other way round.
      final exact = await _gateway.canScheduleExact();
      final desired = <int, _DesiredNotification>{
        for (final r in plan.reminders)
          r.id: _buildDesired(
            id: r.id,
            at: r.fireAt,
            exact: exact,
            title: r.entry.name,
            body: texts.body(r.entry),
            texts: texts,
          ),
        if (refreshAt != null)
          kRefreshNotificationId: _buildDesired(
            id: kRefreshNotificationId,
            at: refreshAt,
            exact: exact,
            title: texts.refreshTitle,
            body: texts.refreshBody,
            texts: texts,
          ),
      };

      final pending = await _gateway.pendingIds();
      final prevItems = _decodeItems(await _store.read());
      final isLegacy = prevItems == null;
      final previous = prevItems ?? const <int, String>{};

      final obsolete = pending.difference(desired.keys.toSet());
      final toSchedule = <_DesiredNotification>[
        for (final item in desired.values)
          if (isLegacy ||
              !pending.contains(item.id) ||
              previous[item.id] != item.fingerprint)
            item,
      ];

      if (!isLegacy && obsolete.isEmpty && toSchedule.isEmpty) {
        return;
      }

      final persisted = <String, String>{};
      final useCancelAll =
          isLegacy ||
          (pending.isNotEmpty && obsolete.length > pending.length ~/ 2);

      if (useCancelAll) {
        await _gateway.cancelAll();
        for (final item in desired.values) {
          if (await _scheduleIfFuture(item, exact, texts)) {
            persisted['${item.id}'] = item.fingerprint;
          }
        }
      } else {
        for (final item in desired.values) {
          if (pending.contains(item.id) &&
              previous[item.id] == item.fingerprint) {
            persisted['${item.id}'] = item.fingerprint;
          }
        }
        for (final id in obsolete) {
          await _gateway.cancel(id);
        }
        for (final item in toSchedule) {
          if (await _scheduleIfFuture(item, exact, texts)) {
            persisted['${item.id}'] = item.fingerprint;
          }
        }
      }

      await _store.write(
        persisted.isEmpty
            ? null
            : jsonEncode({'v': _signatureVersion, 'items': persisted}),
      );
    });
  }

  DateTime _asUtcWallClock(DateTime d) => d.isUtc
      ? d
      : DateTime.utc(
          d.year,
          d.month,
          d.day,
          d.hour,
          d.minute,
          d.second,
          d.millisecond,
          d.microsecond,
        );

  Future<bool> _scheduleIfFuture(
    _DesiredNotification item,
    bool exact,
    ReminderTexts texts,
  ) async {
    final before = _now == null ? null : _asUtcWallClock(_now());
    if (before != null && !item.at.isAfter(before)) return false;
    try {
      await _gateway.schedule(
        id: item.id,
        at: item.at,
        exact: exact,
        title: item.title,
        body: item.body,
        channelName: texts.channelName,
        channelDescription: texts.channelDescription,
      );
      return true;
    } on ArgumentError {
      // Only skip if the clock crossed this item's fire time mid-sync.
      final after = _now == null ? null : _asUtcWallClock(_now());
      if (after != null && !item.at.isAfter(after)) return false;
      rethrow;
    }
  }

  _DesiredNotification _buildDesired({
    required int id,
    required DateTime at,
    required bool exact,
    required String title,
    required String body,
    required ReminderTexts texts,
  }) {
    final fingerprint = jsonEncode([
      exact,
      at.millisecondsSinceEpoch,
      title,
      body,
      texts.channelName,
      texts.channelDescription,
      texts.fingerprint,
    ]);
    return _DesiredNotification(
      id: id,
      at: at,
      title: title,
      body: body,
      fingerprint: fingerprint,
    );
  }

  /// Returns null when the stored signature is missing or uses an older format.
  Map<int, String>? _decodeItems(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, Object?>) return null;
      if (decoded['v'] != _signatureVersion) return null;
      final items = decoded['items'];
      if (items is! Map<String, Object?>) return null;
      final result = <int, String>{};
      for (final entry in items.entries) {
        final id = int.tryParse(entry.key);
        final fp = entry.value;
        if (id == null || fp is! String) return null;
        result[id] = fp;
      }
      return result;
    } on FormatException {
      return null;
    }
  }

  Future<void> _cancelAll() async {
    await _gateway.cancelAll();
    await _store.write(null);
  }

  Future<T> _serialized<T>(Future<T> Function() action) {
    final run = _tail.then((_) => action());
    _tail = run.then<void>((_) {}, onError: (Object _) {});
    return run;
  }
}
