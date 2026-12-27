import 'package:flutter_test/flutter_test.dart';
import 'package:the_blue_pocket/features/timetable/data/timetable_models.dart';
import 'package:the_blue_pocket/features/timetable/reminder_planner.dart';
import 'package:the_blue_pocket/features/timetable/reminder_scheduler.dart';

class _Call {
  final String name;
  final int? id;

  const _Call(this.name, [this.id]);

  @override
  String toString() => id == null ? name : '$name($id)';
}

class _FakeGateway implements NotificationGateway {
  final List<_Call> calls = [];
  final Map<int, ({DateTime at, bool exact, String title, String body})>
  scheduled = {};
  Object? failOnSchedule;
  bool exactAllowed = true;

  @override
  Future<Set<int>> pendingIds() async => scheduled.keys.toSet();

  @override
  Future<void> cancel(int id) async {
    calls.add(_Call('cancel', id));
    scheduled.remove(id);
  }

  @override
  Future<void> cancelAll() async {
    calls.add(const _Call('cancelAll'));
    scheduled.clear();
  }

  @override
  Future<bool> canScheduleExact() async => exactAllowed;

  @override
  Future<void> schedule({
    required int id,
    required DateTime at,
    required bool exact,
    required String title,
    required String body,
    required String channelName,
    required String channelDescription,
  }) async {
    final error = failOnSchedule;
    if (error != null) throw error;
    calls.add(_Call('schedule', id));
    scheduled[id] = (at: at, exact: exact, title: title, body: body);
  }

  int get scheduleCalls => calls.where((c) => c.name == 'schedule').length;
}

class _MemoryStore implements SignatureStore {
  String? value;

  @override
  Future<String?> read() async => value;

  @override
  Future<void> write(String? signature) async => value = signature;
}

ClassEntry _class(int day, int start, {String? room = 'DK 3'}) => ClassEntry(
  key: 'A|$day|$start',
  day: day,
  start: start,
  end: start + 110,
  code: 'A',
  name: 'Circuits $start',
  kind: ClassKind.lecture,
  room: room,
);

ReminderTexts _texts([String language = 'en']) => ReminderTexts(
  channelName: 'Class reminders',
  channelDescription: 'Before class',
  refreshTitle: 'Keep reminders on',
  refreshBody: 'Open the app',
  body: (c) =>
      c.room == null ? 'Starts ${c.start}' : 'Starts ${c.start} · ${c.room}',
  fingerprint: language,
);

// 2026-12-07 is a Monday.
final _now = DateTime(2026, 12, 7, 8);

void main() {
  late _FakeGateway gateway;
  late _MemoryStore store;
  late ReminderScheduler scheduler;

  setUp(() {
    gateway = _FakeGateway();
    store = _MemoryStore();
    scheduler = ReminderScheduler(gateway, store);
  });

  Future<void> sync(
    List<ClassEntry> classes, {
    ReminderTexts? texts,
    DateTime? now,
    DateTime? pausedThrough,
  }) => scheduler.sync(
    classes: classes,
    lead: const Duration(minutes: 15),
    campusNow: now ?? _now,
    horizonDays: 7,
    maxReminders: 50,
    texts: texts ?? _texts(),
    pausedThrough: pausedThrough,
  );

  test('schedules each reminder plus one refresh notice', () async {
    await sync([_class(1, 600), _class(2, 540, room: null)]);

    expect(gateway.scheduled, hasLength(3));
    final bodies = gateway.scheduled.values.map((n) => n.body).toSet();
    expect(bodies, {'Starts 600 · DK 3', 'Starts 540', 'Open the app'});
    expect(gateway.scheduled.containsKey(kRefreshNotificationId), isTrue);
    expect(store.value, isNotNull);
  });

  test('reminders ask for their exact time when that is allowed', () async {
    await sync([_class(1, 600)]);

    expect(gateway.scheduled.values.every((n) => n.exact), isTrue);
  });

  test('without exact timing they are scheduled as inexact', () async {
    gateway.exactAllowed = false;

    await sync([_class(1, 600)]);

    expect(gateway.scheduled, hasLength(2));
    expect(gateway.scheduled.values.any((n) => n.exact), isFalse);
  });

  test('allowing exact timing later schedules them again', () async {
    gateway.exactAllowed = false;
    await sync([_class(1, 600)]);
    gateway.exactAllowed = true;
    gateway.calls.clear();

    await sync([_class(1, 600)]);

    expect(gateway.scheduleCalls, 2);
    expect(gateway.scheduled.values.every((n) => n.exact), isTrue);
  });

  test('losing exact timing schedules them again as inexact', () async {
    await sync([_class(1, 600)]);
    gateway.exactAllowed = false;
    gateway.calls.clear();

    await sync([_class(1, 600)]);

    expect(gateway.scheduleCalls, 2);
    expect(gateway.scheduled.values.any((n) => n.exact), isFalse);
  });

  test('an unchanged plan is left alone', () async {
    await sync([_class(1, 600)]);
    gateway.calls.clear();

    await sync([_class(1, 600)]);

    expect(gateway.calls, isEmpty);
  });

  test('a changed class replaces what was scheduled', () async {
    await sync([_class(1, 600)]);
    gateway.calls.clear();

    await sync([_class(1, 660)]);

    expect(gateway.calls.any((c) => c.name == 'cancel'), isTrue);
    expect(gateway.scheduled.values.any((n) => n.body.contains('660')), isTrue);
    expect(
      gateway.scheduled.values.any((n) => n.body.contains('600')),
      isFalse,
    );
  });

  test('a room-only edit reschedules the affected reminder', () async {
    await sync([_class(1, 600, room: 'DK 3')]);
    gateway.calls.clear();

    await sync([_class(1, 600, room: 'DK 5')]);

    expect(gateway.scheduleCalls, 1);
    expect(
      gateway.scheduled.values.any((n) => n.body.contains('DK 5')),
      isTrue,
    );
  });

  test('a new language replaces the texts', () async {
    await sync([_class(1, 600)]);
    gateway.calls.clear();

    await sync([_class(1, 600)], texts: _texts('ms'));

    expect(gateway.scheduleCalls, 2);
  });

  test('daily roll-forward diffs instead of cancelling all', () async {
    final classes = [
      _class(1, 600),
      _class(2, 600),
      _class(3, 600),
      _class(4, 600),
    ];
    await sync(classes, now: DateTime(2026, 12, 7, 8));
    gateway.calls.clear();

    // Advance one day: existing IDs that stay in the window remain untouched.
    await sync(classes, now: DateTime(2026, 12, 8, 8));

    expect(gateway.calls.where((c) => c.name == 'cancelAll'), isEmpty);
    expect(gateway.calls.where((c) => c.name == 'cancel'), hasLength(1));
    expect(gateway.scheduleCalls, 2); // new day-7 class + moved refresh notice
  });

  test('legacy non-JSON signature triggers one clean rebuild', () async {
    store.value = 'exact=true|old-format';
    await sync([_class(1, 600)]);

    expect(gateway.calls.first.name, 'cancelAll');
    expect(gateway.scheduled, hasLength(2));
  });

  test(
    'minute-boundary expiration skips past-due item without wiping others',
    () async {
      var clock = DateTime.utc(2026, 12, 7, 8, 44, 59);
      final liveScheduler = ReminderScheduler(gateway, store, now: () => clock);

      // Non-expiration ArgumentError must still surface rather than silently dropping.
      gateway.failOnSchedule = ArgumentError('Must be a date in the future');
      await expectLater(
        liveScheduler.sync(
          classes: [_class(1, 540), _class(2, 600)],
          lead: const Duration(minutes: 15),
          campusNow: clock,
          horizonDays: 7,
          maxReminders: 50,
          texts: _texts(),
        ),
        throwsA(isA<ArgumentError>()),
      );

      // Clock already past first item before schedule() is invoked skips it cleanly.
      gateway.failOnSchedule = null;
      clock = DateTime.utc(2026, 12, 7, 8, 45, 1);
      await liveScheduler.sync(
        classes: [_class(1, 540), _class(2, 600)],
        lead: const Duration(minutes: 15),
        campusNow: DateTime.utc(2026, 12, 7, 8, 44, 59),
        horizonDays: 7,
        maxReminders: 50,
        texts: _texts(),
      );

      expect(
        gateway.scheduled.values.any((n) => n.body.contains('600')),
        isTrue,
      );
      expect(
        gateway.scheduled.values.any((n) => n.body.contains('540')),
        isFalse,
      );
    },
  );

  test('notifications the system dropped are scheduled again', () async {
    await sync([_class(1, 600)]);
    final dropped = gateway.scheduled.keys.first;
    gateway.scheduled.remove(dropped);
    gateway.calls.clear();

    await sync([_class(1, 600)]);

    expect(gateway.scheduled, hasLength(2));
  });

  test('a plan with nothing in it cancels everything', () async {
    await sync([_class(1, 600)]);

    await sync(const []);

    expect(gateway.scheduled, isEmpty);
    expect(store.value, isNull);
  });

  test('a pause keeps only the nudge to resume', () async {
    await sync([_class(1, 600)], pausedThrough: DateTime.utc(2026, 12, 30));

    expect(gateway.scheduled.keys.toList(), [kRefreshNotificationId]);
  });

  test('a failure is reported and the next sync still works', () async {
    gateway.failOnSchedule = StateError('boom');
    await expectLater(sync([_class(1, 600)]), throwsA(isA<StateError>()));
    expect(store.value, isNull);

    gateway.failOnSchedule = null;
    await sync([_class(1, 600)]);

    expect(gateway.scheduled, hasLength(2));
  });

  test('overlapping calls run one after the other', () async {
    final first = sync([_class(1, 600)]);
    final second = sync([_class(1, 660)]);
    await Future.wait([first, second]);

    // The later request wins, and nothing from the first survives it.
    expect(gateway.scheduled.values.any((n) => n.body.contains('660')), isTrue);
    expect(
      gateway.scheduled.values.any((n) => n.body.contains('600')),
      isFalse,
    );
  });

  test('a queued sync that a newer one replaces is skipped', () async {
    final first = sync([_class(1, 600)]);
    final second = sync([_class(1, 660)]);
    final third = sync([_class(1, 720)]);
    await Future.wait([first, second, third]);

    // Three runs would each cancel and reschedule everything.
    expect(gateway.calls.where((c) => c.name == 'cancelAll'), hasLength(1));
    expect(gateway.scheduled.values.any((n) => n.body.contains('720')), isTrue);
    expect(
      gateway.scheduled.values.any(
        (n) => n.body.contains('600') || n.body.contains('660'),
      ),
      isFalse,
    );
  });

  test('a cancelAll queued after a sync skips the queued sync', () async {
    final pending = sync([_class(1, 600)]);
    final cancel = scheduler.cancelAll();
    await Future.wait([pending, cancel]);

    expect(gateway.scheduleCalls, 0);
    expect(gateway.scheduled, isEmpty);
    expect(store.value, isNull);
  });

  test('a sync queued after a cancelAll schedules again', () async {
    final first = sync([_class(1, 600)]);
    final cancel = scheduler.cancelAll();
    final second = sync([_class(1, 660)]);
    await Future.wait([first, cancel, second]);

    expect(gateway.scheduled.values.any((n) => n.body.contains('660')), isTrue);
  });

  test('cancelAll clears the notifications and the remembered plan', () async {
    await sync([_class(1, 600)]);

    await scheduler.cancelAll();

    expect(gateway.scheduled, isEmpty);
    expect(store.value, isNull);
  });

  test('local-typed now clock is compared as UTC wall-clock time', () async {
    // Even if `now` is a non-UTC DateTime representing 08:44:59 on campus,
    // a class starting at 09:00 (fireAt 08:45:00 UTC) must still be scheduled.
    final localClock = DateTime(2026, 12, 7, 8, 44, 59);
    final liveScheduler = ReminderScheduler(
      gateway,
      store,
      now: () => localClock,
    );

    await liveScheduler.sync(
      classes: [_class(1, 540)],
      lead: const Duration(minutes: 15),
      campusNow: DateTime.utc(2026, 12, 7, 8, 44, 59),
      horizonDays: 7,
      maxReminders: 50,
      texts: _texts(),
    );

    expect(gateway.scheduled.values.any((n) => n.body.contains('540')), isTrue);
  });

  test('crossing fire time mid-sync with local-typed clock skips instead of throwing', () async {
    var clock = DateTime(2026, 12, 7, 8, 44, 59);
    final liveScheduler = ReminderScheduler(gateway, store, now: () => clock);

    gateway.failOnSchedule = ArgumentError('Must be a date in the future');
    final future = liveScheduler.sync(
      classes: [_class(1, 540)],
      lead: const Duration(minutes: 15),
      campusNow: DateTime.utc(2026, 12, 7, 8, 44, 59),
      horizonDays: 7,
      maxReminders: 50,
      texts: _texts(),
    );
    clock = DateTime(2026, 12, 7, 8, 45, 1);

    await future;
    expect(gateway.scheduled, isEmpty);
  });
}
