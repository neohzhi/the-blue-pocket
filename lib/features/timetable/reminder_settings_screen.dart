import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:the_blue_pocket/core/widgets/app_snack_bar.dart';
import 'package:the_blue_pocket/core/widgets/glass/glass_scaffold.dart';
import 'package:the_blue_pocket/features/settings/widgets/settings_section.dart';
import 'package:the_blue_pocket/features/timetable/providers/reminder_providers.dart';
import 'package:the_blue_pocket/features/timetable/providers/timetable_providers.dart';
import 'package:the_blue_pocket/features/timetable/services/reminder_service.dart';
import 'package:the_blue_pocket/features/timetable/timetable_schedule.dart';
import 'package:the_blue_pocket/features/timetable/widgets/reminder_help.dart';
import 'package:the_blue_pocket/l10n/locale_provider.dart';
import 'package:the_blue_pocket/shared/campus/time_provider.dart';

class ReminderSettingsScreen extends ConsumerStatefulWidget {
  const ReminderSettingsScreen({super.key});

  @override
  ConsumerState<ReminderSettingsScreen> createState() =>
      _ReminderSettingsScreenState();
}

class _ReminderSettingsScreenState
    extends ConsumerState<ReminderSettingsScreen> {
  late Future<bool> _permitted = ReminderService.permissionGranted();
  late Future<int> _scheduled = ReminderService.pendingReminderCount();

  void _refreshStatus() => setState(() {
    _permitted = ReminderService.permissionGranted();
    _scheduled = ReminderService.pendingReminderCount();
  });

  Future<void> _setEnabled(bool on) async {
    final notifier = ref.read(reminderPrefsProvider.notifier);
    if (!on) return notifier.setEnabled(false);

    final t = ref.read(translationProvider);
    final messenger = ScaffoldMessenger.of(context);
    final scheme = Theme.of(context).colorScheme;
    if (ref.read(timetableSelectionProvider) == null) {
      showAppSnackBar(messenger, scheme, t('reminders_need_group'));
      return;
    }
    if (await ReminderService.requestPermission()) {
      await notifier.setEnabled(true);
    } else {
      showAppSnackBar(messenger, scheme, t('reminders_blocked'));
    }
    if (mounted) _refreshStatus();
  }

  Future<void> _pickPause(ReminderPrefs prefs) async {
    final notifier = ref.read(reminderPrefsProvider.notifier);
    final now = toCampusTime(DateTime.now());
    final today = DateTime(now.year, now.month, now.day);
    final current = prefs.pausedThrough;
    final picked = await showDatePicker(
      context: context,
      firstDate: today,
      lastDate: today.add(const Duration(days: 120)),
      initialDate: current != null && isPausedOn(current, now)
          ? DateTime(current.year, current.month, current.day)
          : today.add(const Duration(days: 7)),
    );
    if (picked == null) return;
    await notifier.setPausedThrough(
      DateTime.utc(picked.year, picked.month, picked.day),
    );
    if (mounted) _refreshStatus();
  }

  Future<void> _resume() async {
    await ref.read(reminderPrefsProvider.notifier).setPausedThrough(null);
    if (mounted) _refreshStatus();
  }

  @override
  Widget build(BuildContext context) {
    final t = ref.watch(translationProvider);
    final prefs = ref.watch(reminderPrefsProvider);
    final theme = Theme.of(context);
    final bottom = MediaQuery.of(context).padding.bottom + 30.0;
    final pausedThrough = prefs.pausedThrough;
    final paused =
        pausedThrough != null &&
        isPausedOn(pausedThrough, toCampusTime(DateTime.now()));

    return GlassScaffold(
      appBar: AppBar(title: Text(t('reminders_title')), centerTitle: true),
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: EdgeInsets.fromLTRB(0, 12, 0, bottom),
          children: [
            GroupedCard(
              child: Column(
                children: [
                  SwitchListTile(
                    title: Text(t('reminders_switch')),
                    value: prefs.enabled,
                    onChanged: _setEnabled,
                  ),
                  const Divider(height: 1),
                  ListTile(
                    enabled: prefs.enabled,
                    title: Text(t('reminders_pause')),
                    subtitle: Text(
                      paused
                          ? t('reminders_paused_until', {
                              'date': MaterialLocalizations.of(context)
                                  .formatMediumDate(
                                    DateTime(
                                      pausedThrough.year,
                                      pausedThrough.month,
                                      pausedThrough.day,
                                    ),
                                  ),
                            })
                          : t('reminders_pause_hint'),
                    ),
                    trailing: paused
                        ? IconButton(
                            tooltip: t('reminders_resume'),
                            icon: const Icon(Icons.close),
                            onPressed: prefs.enabled ? _resume : null,
                          )
                        : null,
                    onTap: prefs.enabled ? () => _pickPause(prefs) : null,
                  ),
                ],
              ),
            ),
            FutureBuilder<bool>(
              future: _permitted,
              builder: (context, snapshot) =>
                  prefs.enabled && snapshot.data == false
                  ? Padding(
                      padding: const EdgeInsets.fromLTRB(32, 12, 32, 0),
                      child: Text(
                        t('reminders_blocked'),
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.error,
                        ),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
            const SizedBox(height: 28),
            SettingsSection(
              title: t('reminders_lead_label'),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: SegmentedButton<int>(
                  showSelectedIcon: false,
                  segments: [
                    for (final minutes in kReminderLeadMinutes)
                      ButtonSegment(
                        value: minutes,
                        label: Text('$minutes'),
                        tooltip: t('reminders_lead_a11y', {
                          'minutes': '$minutes',
                        }),
                      ),
                  ],
                  selected: {prefs.leadMinutes},
                  onSelectionChanged: prefs.enabled
                      ? (selection) => ref
                            .read(reminderPrefsProvider.notifier)
                            .setLeadMinutes(selection.first)
                      : null,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(32, 20, 32, 0),
              child: Text(
                t('reminders_footer'),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            const SizedBox(height: 28),
            ReminderHelp(permitted: _permitted, scheduled: _scheduled),
          ],
        ),
      ),
    );
  }
}
