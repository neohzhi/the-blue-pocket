import 'dart:async' show unawaited;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:the_blue_pocket/core/storage/safe_prefs.dart';
import 'package:the_blue_pocket/features/timetable/providers/timetable_overrides_provider.dart';
import 'package:the_blue_pocket/features/timetable/providers/timetable_providers.dart';
import 'package:the_blue_pocket/features/timetable/services/reminder_service.dart';
import 'package:the_blue_pocket/l10n/locale_provider.dart';
import 'package:the_blue_pocket/shared/campus/time_provider.dart';

const List<int> kReminderLeadMinutes = [5, 10, 15, 30];
const int _defaultLeadMinutes = 15;

class ReminderPrefs {
  final bool enabled;
  final int leadMinutes;

  const ReminderPrefs({
    this.enabled = false,
    this.leadMinutes = _defaultLeadMinutes,
  });
}

class ReminderPrefsNotifier extends Notifier<ReminderPrefs> {
  static const _enabledKey = 'timetable_reminders_enabled';
  static const _leadKey = 'timetable_reminder_lead';

  @override
  ReminderPrefs build() => const ReminderPrefs();

  /// Called before runApp.
  Future<void> load() => withPrefs('reminder prefs', (prefs) async {
    final lead = prefs.getInt(_leadKey);
    state = ReminderPrefs(
      enabled: prefs.getBool(_enabledKey) ?? false,
      leadMinutes: kReminderLeadMinutes.contains(lead)
          ? lead!
          : _defaultLeadMinutes,
    );
  });

  Future<void> setEnabled(bool enabled) async {
    state = ReminderPrefs(enabled: enabled, leadMinutes: state.leadMinutes);
    await withPrefs(
      'reminder prefs',
      (prefs) => prefs.setBool(_enabledKey, enabled),
    );
  }

  Future<void> setLeadMinutes(int minutes) async {
    state = ReminderPrefs(enabled: state.enabled, leadMinutes: minutes);
    await withPrefs(
      'reminder prefs',
      (prefs) => prefs.setInt(_leadKey, minutes),
    );
  }
}

final reminderPrefsProvider =
    NotifierProvider<ReminderPrefsNotifier, ReminderPrefs>(
      ReminderPrefsNotifier.new,
    );

/// Bumped when the app returns to the foreground, so the schedule is rebuilt
/// and its window moves forward.
class ReminderResyncNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void request() => state++;
}

final reminderResyncProvider = NotifierProvider<ReminderResyncNotifier, int>(
  ReminderResyncNotifier.new,
);

/// Side-effect-only provider that keeps scheduled reminders in step with the
/// chosen group, the reminder settings and the language. Watch it once near
/// the app root.
final reminderSyncProvider = Provider<void>((ref) {
  void sync() {
    final prefs = ref.read(reminderPrefsProvider);
    if (!prefs.enabled) {
      unawaited(ReminderService.cancelAll());
      return;
    }
    final selected = ref.read(selectedGroupProvider);
    // While loading, or if loading failed, leave what is already scheduled.
    if (selected.isLoading || selected.hasError) return;
    final classes = ref.read(effectiveClassesProvider);
    if (classes == null) {
      unawaited(ReminderService.cancelAll());
      return;
    }
    unawaited(
      ReminderService.sync(
        classes: classes,
        lead: Duration(minutes: prefs.leadMinutes),
        campusNow: toCampusTime(DateTime.now()),
        t: ref.read(translationProvider),
      ),
    );
  }

  ref.listen(reminderPrefsProvider, (_, _) => sync());
  ref.listen(effectiveClassesProvider, (_, _) => sync());
  ref.listen(translationProvider, (_, _) => sync());
  ref.listen(reminderResyncProvider, (_, _) => sync());

  sync();
});
