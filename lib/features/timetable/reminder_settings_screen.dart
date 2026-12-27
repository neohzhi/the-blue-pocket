import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:the_blue_pocket/core/theme/uni_map_accents.dart';
import 'package:the_blue_pocket/core/utils/app_settings.dart';
import 'package:the_blue_pocket/core/widgets/app_snack_bar.dart';
import 'package:the_blue_pocket/core/widgets/glass/glass_card.dart';
import 'package:the_blue_pocket/core/widgets/glass/glass_scaffold.dart';
import 'package:the_blue_pocket/core/widgets/grouped_rows.dart';
import 'package:the_blue_pocket/features/timetable/providers/reminder_providers.dart';
import 'package:the_blue_pocket/features/timetable/providers/timetable_providers.dart';
import 'package:the_blue_pocket/features/timetable/services/reminder_service.dart';
import 'package:the_blue_pocket/features/timetable/timetable_picker_screen.dart';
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

class _ReminderSettingsScreenState extends ConsumerState<ReminderSettingsScreen>
    with WidgetsBindingObserver {
  late Future<bool> _permitted = ReminderService.permissionGranted();
  late Future<bool> _exact = ReminderService.exactTimingAllowed();
  late Future<int> _scheduled = ReminderService.pendingReminderCount();
  bool _asking = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// The person may have just allowed notifications in the phone's settings;
  /// without this the "blocked" note stays until they leave the screen.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refreshStatus();
  }

  void _refreshStatus() => setState(() {
    _permitted = ReminderService.permissionGranted();
    _exact = ReminderService.exactTimingAllowed();
    _scheduled = ReminderService.pendingReminderCount();
  });

  Future<void> _setEnabled(bool on) async {
    final notifier = ref.read(reminderPrefsProvider.notifier);
    if (!on) {
      await notifier.setEnabled(false);
      if (mounted) _refreshStatus();
      return;
    }

    // A second request while the prompt is up fails and would show "blocked".
    if (_asking) return;
    _asking = true;
    final t = ref.read(translationProvider);
    final messenger = ScaffoldMessenger.of(context);
    final scheme = Theme.of(context).colorScheme;
    try {
      // Wait if the group is still loading so we don't falsely warn.
      Object? group;
      try {
        group = await ref.read(selectedGroupProvider.future);
      } catch (_) {
        group = null;
      }
      if (!mounted) return;
      if (group == null) {
        showAppSnackBar(messenger, scheme, t('reminders_need_group'));
        return;
      }
      if (await ReminderService.requestPermission()) {
        await notifier.setEnabled(true);
      } else if (mounted) {
        showAppSnackBar(
          messenger,
          scheme,
          t('reminders_blocked'),
          actionLabel: t('map_action_open_settings'),
          onAction: openAppSystemSettings,
        );
      }
    } finally {
      _asking = false;
    }
    if (mounted) _refreshStatus();
  }

  Future<void> _allowExactTiming() async {
    // A second request while the system screen is up would fail.
    if (_asking) return;
    _asking = true;
    try {
      await ReminderService.requestExactTiming();
    } finally {
      _asking = false;
    }
    if (!mounted) return;
    // Reminders set before the grant are still the late kind; queue resync
    // before reading pending counts so status reflects the updated schedule.
    ref.read(reminderResyncProvider.notifier).request();
    _refreshStatus();
  }

  void _chooseGroup() => Navigator.of(context).push(
    MaterialPageRoute<void>(builder: (_) => const TimetablePickerScreen()),
  );

  Future<void> _pickPause(ReminderPrefs prefs) async {
    final notifier = ref.read(reminderPrefsProvider.notifier);
    final now = ref.read(campusTimeProvider);
    final today = DateTime(now.year, now.month, now.day);
    final lastDate = DateTime(today.year, today.month, today.day + 120);
    final current = prefs.pausedThrough;
    var initialDate = current != null && isPausedOn(current, now)
        ? DateTime(current.year, current.month, current.day)
        : DateTime(today.year, today.month, today.day + 7);
    if (initialDate.isBefore(today)) initialDate = today;
    if (initialDate.isAfter(lastDate)) initialDate = lastDate;
    final picked = await showDatePicker(
      context: context,
      firstDate: today,
      lastDate: lastDate,
      initialDate: initialDate,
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
    final group = ref.watch(selectedGroupProvider);
    // Reminders are on, but the saved group is gone: nothing can be scheduled,
    // so say so rather than leave the switch on and silent.
    final groupMissing =
        prefs.enabled &&
        ref.watch(timetableSelectionProvider) != null &&
        group.hasValue &&
        group.value == null;
    final campusNow = ref.watch(campusTimeProvider);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final bottom = MediaQuery.of(context).padding.bottom + 30.0;
    final pausedThrough = prefs.pausedThrough;
    final paused =
        pausedThrough != null && isPausedOn(pausedThrough, campusNow);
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
        : null;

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
                  ? _StatusNote(
                      message: t('reminders_blocked'),
                      actionLabel: t('map_action_open_settings'),
                      onAction: openAppSystemSettings,
                    )
                  : const SizedBox.shrink(),
            ),
            FutureBuilder<bool>(
              future: _exact,
              builder: (context, snapshot) =>
                  prefs.enabled && snapshot.data == false
                  ? _StatusNote(
                      message: t('reminders_exact_off'),
                      actionLabel: t('reminders_exact_allow'),
                      onAction: _allowExactTiming,
                      isError: false,
                    )
                  : const SizedBox.shrink(),
            ),
            if (groupMissing)
              _StatusNote(
                message: t('timetable_stale_body'),
                actionLabel: t('timetable_choose_group'),
                onAction: _chooseGroup,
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
                          ? (selection) async {
                              await ref
                                  .read(reminderPrefsProvider.notifier)
                                  .setLeadMinutes(selection.first);
                              if (mounted) _refreshStatus();
                            }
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
            const SizedBox(height: 28),
            ReminderHelp(
              permitted: _permitted,
              exact: _exact,
              scheduled: _scheduled,
            ),
          ],
        ),
      ),
    );
  }
}

/// Something that stops reminders, with the one action that fixes it.
class _StatusNote extends StatelessWidget {
  final String message;
  final String actionLabel;
  final VoidCallback onAction;

  /// Red for something that stops reminders; plain for a way to improve them.
  final bool isError;

  const _StatusNote({
    required this.message,
    required this.actionLabel,
    required this.onAction,
    this.isError = true,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(32, 12, 32, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            message,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: isError
                  ? theme.colorScheme.error
                  : theme.colorScheme.onSurfaceVariant,
            ),
          ),
          TextButton(
            onPressed: onAction,
            style: TextButton.styleFrom(
              padding: EdgeInsets.zero,
              minimumSize: const Size(48, 48),
              alignment: AlignmentDirectional.centerStart,
            ),
            child: Text(actionLabel),
          ),
        ],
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

  /// Shown only while a pause is active; the title says the rest.
  final String? subtitle;
  final bool paused;
  final String resumeTooltip;
  final VoidCallback onTap;
  final VoidCallback onResume;

  const _PauseRow({
    required this.enabled,
    required this.title,
    this.subtitle,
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
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              button: true,
              enabled: enabled,
              label: subtitle == null ? title : '$title, $subtitle',
              onTap: enabled ? onTap : null,
              child: InkWell(
                onTap: enabled ? onTap : null,
                excludeFromSemantics: true,
                borderRadius: BorderRadius.circular(12),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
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
                            mainAxisSize: MainAxisSize.min,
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
                              if (subtitle != null) ...[
                                const SizedBox(height: 2),
                                Text(
                                  subtitle!,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: subtitleColor,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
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
