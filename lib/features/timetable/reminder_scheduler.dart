import 'package:the_blue_pocket/features/timetable/data/timetable_models.dart';
import 'package:the_blue_pocket/features/timetable/reminder_planner.dart';

/// The platform side of reminders, implemented over the notifications plugin.
abstract interface class NotificationGateway {
  Future<Set<int>> pendingIds();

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

/// Keeps the scheduled notifications in step with the planned ones. Calls run
/// one at a time so overlapping ones can't interleave their cancel and
/// schedule steps; one failing doesn't stop the next.
class ReminderScheduler {
  final NotificationGateway _gateway;
  final SignatureStore _store;
  Future<void> _tail = Future.value();
  int _syncTickets = 0;

  ReminderScheduler(this._gateway, this._store);

  Future<void> cancelAll() => _serialized(_cancelAll);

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
      final plan = planReminders(
        classes: classes,
        campusNow: campusNow,
        lead: lead,
        horizonDays: horizonDays,
        maxReminders: maxReminders,
        pausedThrough: pausedThrough,
      );
      final refreshAt = plan.refreshAt;
      final expected = {
        for (final r in plan.reminders) r.id,
        if (refreshAt != null) kRefreshNotificationId,
      };
      if (expected.isEmpty) return _cancelAll();

      // Part of the signature: reminders set without exact timing must be
      // set again once it is allowed, and the other way round.
      final exact = await _gateway.canScheduleExact();
      final signature = [
        'exact=$exact',
        for (final r in plan.reminders)
          '${r.id}@${r.fireAt.millisecondsSinceEpoch}',
        if (refreshAt != null) 'refresh@${refreshAt.millisecondsSinceEpoch}',
        texts.fingerprint,
      ].join('|');
      final pending = await _gateway.pendingIds();
      if (pending.length == expected.length &&
          pending.containsAll(expected) &&
          await _store.read() == signature) {
        return;
      }

      await _gateway.cancelAll();
      for (final r in plan.reminders) {
        await _gateway.schedule(
          id: r.id,
          at: r.fireAt,
          exact: exact,
          title: r.entry.name,
          body: texts.body(r.entry),
          channelName: texts.channelName,
          channelDescription: texts.channelDescription,
        );
      }
      if (refreshAt != null) {
        await _gateway.schedule(
          id: kRefreshNotificationId,
          at: refreshAt,
          exact: exact,
          title: texts.refreshTitle,
          body: texts.refreshBody,
          channelName: texts.channelName,
          channelDescription: texts.channelDescription,
        );
      }
      await _store.write(signature);
    });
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
