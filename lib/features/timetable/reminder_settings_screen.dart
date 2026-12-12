import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:the_blue_pocket/core/theme/uni_map_accents.dart';
import 'package:the_blue_pocket/core/widgets/app_snack_bar.dart';
import 'package:the_blue_pocket/core/widgets/glass/glass_card.dart';
import 'package:the_blue_pocket/core/widgets/glass/glass_scaffold.dart';
import 'package:the_blue_pocket/core/widgets/grouped_rows.dart';
import 'package:the_blue_pocket/features/settings/settings_constants.dart';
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
    final now = ref.read(campusTimeProvider);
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
    final campusNow = ref.watch(campusTimeProvider);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final bottom = MediaQuery.of(context).padding.bottom + 30.0;
    final pausedThrough = prefs.pausedThrough;
    final paused = pausedThrough != null && isPausedOn(pausedThrough, campusNow);
    final pauseSubtitle = paused
        ? t('reminders_paused_until', {
            'date': MaterialLocalizations.of(context).formatMediumDate(
              DateTime(
                pausedThrough.year,
                pausedThrough.month,
                pausedThrough.day,
              ),
            ),
          })
        : t('reminders_pause_hint');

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
                  _ReminderToggleRow(
                    label: t('reminders_switch'),
                    value: prefs.enabled,
                    onChanged: _setEnabled,
                  ),
                  const RowDivider(),
                  _PauseRow(
                    enabled: prefs.enabled,
                    title: t('reminders_pause'),
                    subtitle: pauseSubtitle,
                    paused: paused,
                    resumeTooltip: t('reminders_resume'),
                    onTap: () => _pickPause(prefs),
                    onResume: _resume,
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
                          color: scheme.error,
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
                child: GlassCard(
                  borderRadius: 18,
                  enableBlur: false,
                  padding: const EdgeInsets.all(4),
                  child: SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<int>(
                      showSelectedIcon: false,
                      segments: [
                        for (final minutes in kReminderLeadMinutes)
                          ButtonSegment(
                            value: minutes,
                            label: ExcludeSemantics(
                              child: Text(
                                '$minutes',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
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
                      style: SegmentedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          vertical: 16,
                          horizontal: 4,
                        ),
                        side: BorderSide.none,
                        backgroundColor: Colors.transparent,
                        selectedBackgroundColor: scheme.primary.withValues(
                          alpha: isDark ? 0.28 : 0.20,
                        ),
                        selectedForegroundColor: isDark
                            ? scheme.onPrimaryContainer
                            : scheme.primary,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(32, 20, 32, 0),
              child: Text(
                t('reminders_footer'),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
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

class _ReminderToggleRow extends StatelessWidget {
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _ReminderToggleRow({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return MergeSemantics(
      child: Semantics(
        toggled: value,
        label: label,
        onTap: () => onChanged(!value),
        child: InkWell(
          onTap: () => onChanged(!value),
          excludeFromSemantics: true,
          child: Container(
            constraints: const BoxConstraints(minHeight: kSettingsRowHeight),
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                const RowIconBadge(
                  icon: Icons.notifications_outlined,
                  color: UniMapAccents.blue,
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: ExcludeSemantics(
                    child: Text(
                      label,
                      style: TextStyle(
                        fontWeight: FontWeight.w500,
                        fontSize: 15.5,
                        color: scheme.onSurface,
                      ),
                    ),
                  ),
                ),
                ExcludeSemantics(
                  child: Switch(
                    value: value,
                    onChanged: onChanged,
                    activeThumbColor: scheme.primary,
                    activeTrackColor: scheme.primary.withValues(alpha: 0.3),
                    inactiveThumbColor: scheme.outline,
                    inactiveTrackColor: scheme.outlineVariant.withValues(
                      alpha: 0.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PauseRow extends StatelessWidget {
  final bool enabled;
  final String title;
  final String subtitle;
  final bool paused;
  final String resumeTooltip;
  final VoidCallback onTap;
  final VoidCallback onResume;

  const _PauseRow({
    required this.enabled,
    required this.title,
    required this.subtitle,
    required this.paused,
    required this.resumeTooltip,
    required this.onTap,
    required this.onResume,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final titleColor = enabled
        ? scheme.onSurface
        : scheme.onSurface.withValues(alpha: 0.38);
    final subtitleColor = enabled
        ? scheme.onSurfaceVariant
        : scheme.onSurfaceVariant.withValues(alpha: 0.38);

    return Container(
      constraints: const BoxConstraints(minHeight: kSettingsRowHeight),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              button: true,
              enabled: enabled,
              label: '$title, $subtitle',
              onTap: enabled ? onTap : null,
              child: InkWell(
                onTap: enabled ? onTap : null,
                excludeFromSemantics: true,
                borderRadius: BorderRadius.circular(12),
                child: Row(
                  children: [
                    Opacity(
                      opacity: enabled ? 1.0 : 0.38,
                      child: const RowIconBadge(
                        icon: Icons.pause_circle_outline,
                        color: UniMapAccents.gold,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: ExcludeSemantics(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              style: TextStyle(
                                fontWeight: FontWeight.w500,
                                fontSize: 15.5,
                                color: titleColor,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              subtitle,
                              style: TextStyle(
                                fontSize: 12.5,
                                color: subtitleColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (paused) ...[
            const SizedBox(width: 4),
            IconButton(
              tooltip: resumeTooltip,
              icon: const Icon(Icons.close),
              onPressed: enabled ? onResume : null,
            ),
          ],
        ],
      ),
    );
  }
}
