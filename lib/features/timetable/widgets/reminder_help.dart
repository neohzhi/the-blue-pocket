import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:the_blue_pocket/core/utils/app_settings.dart';
import 'package:the_blue_pocket/core/widgets/grouped_rows.dart';
import 'package:the_blue_pocket/features/timetable/providers/reminder_providers.dart';
import 'package:the_blue_pocket/features/timetable/providers/timetable_overrides_provider.dart';
import 'package:the_blue_pocket/features/timetable/providers/timetable_providers.dart';
import 'package:the_blue_pocket/features/timetable/reminder_planner.dart';
import 'package:the_blue_pocket/features/timetable/services/reminder_service.dart';
import 'package:the_blue_pocket/features/timetable/timetable_schedule.dart';
import 'package:the_blue_pocket/features/timetable/widgets/timetable_labels.dart';
import 'package:the_blue_pocket/l10n/locale_provider.dart';
import 'package:the_blue_pocket/shared/campus/time_format.dart';
import 'package:the_blue_pocket/shared/campus/time_provider.dart';

/// "Reminders not arriving?": tips for phones that delay notifications, and
/// what the app itself knows, so a problem can be told apart from a setting.
class ReminderHelp extends ConsumerWidget {
  final Future<bool> permitted;
  final Future<bool> exact;
  final Future<int> scheduled;

  const ReminderHelp({
    super.key,
    required this.permitted,
    required this.exact,
    required this.scheduled,
  });

  static const _none = '—';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationProvider);
    final prefs = ref.watch(reminderPrefsProvider);
    final classes = ref.watch(effectiveClassesProvider);
    final selection = ref.watch(timetableSelectionProvider);
    final semester = selection == null
        ? null
        : ref
              .watch(timetableIndexProvider)
              .value
              ?.semester(selection.semesterId);
    final now = campusClock(ref.watch(campusTimeProvider));

    final next = prefs.enabled && classes != null
        ? planReminders(
            classes: classes,
            campusNow: now,
            lead: Duration(minutes: prefs.leadMinutes),
            horizonDays: ReminderService.horizonDays,
            maxReminders: 1,
            pausedThrough: prefs.pausedThrough,
          ).reminders.firstOrNull
        : null;
    final today = DateTime.utc(now.year, now.month, now.day);

    final nextText = next == null
        ? _none
        : '${relativeDayLabel(t, DateTime.utc(next.fireAt.year, next.fireAt.month, next.fireAt.day), today)} · '
              '${formatTimeLocalized(context, minutesToTimeOfDay(next.fireAt.hour * 60 + next.fireAt.minute))}';
    final dataText = semester == null ? _none : semesterLabel(t, semester);

    return GroupedCard(
      child: ExpansionTile(
        // The card already frames it; the default borders would double up.
        shape: const Border(),
        collapsedShape: const Border(),
        title: Text(t('reminders_help_title')),
        childrenPadding: const EdgeInsets.only(bottom: 8),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                t('reminders_help_body'),
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                t('reminders_help_battery'),
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
          ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Padding(
              padding: const EdgeInsetsDirectional.only(start: 8),
              child: TextButton(
                onPressed: openAppSystemSettings,
                child: Text(t('map_action_open_settings')),
              ),
            ),
          ),
          _FutureRow<bool>(
            label: t('reminders_diag_allowed'),
            future: permitted,
            format: (ok) => ok ? t('common_yes') : t('common_no'),
          ),
          _FutureRow<bool>(
            label: t('reminders_diag_exact'),
            future: exact,
            format: (ok) => ok ? t('common_yes') : t('common_no'),
          ),
          _FutureRow<int>(
            label: t('reminders_diag_scheduled'),
            future: scheduled,
            format: (count) => '$count',
          ),
          ListTile(
            title: Text(t('reminders_diag_next')),
            subtitle: Text(nextText),
          ),
          ListTile(
            title: Text(t('reminders_diag_data')),
            subtitle: Text(dataText),
          ),
        ],
      ),
    );
  }
}

/// A status line whose value is still loading; shows a dash until it arrives.
class _FutureRow<T> extends StatelessWidget {
  final String label;
  final Future<T> future;
  final String Function(T) format;

  const _FutureRow({
    required this.label,
    required this.future,
    required this.format,
  });

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<T>(
      future: future,
      builder: (context, snapshot) => ListTile(
        title: Text(label),
        subtitle: Text(
          snapshot.hasData ? format(snapshot.data as T) : ReminderHelp._none,
        ),
      ),
    );
  }
}
