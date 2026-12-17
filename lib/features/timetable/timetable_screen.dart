import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:the_blue_pocket/core/widgets/glass/glass_card.dart';
import 'package:the_blue_pocket/core/widgets/glass/glass_scaffold.dart';
import 'package:the_blue_pocket/core/widgets/glass/option_sheet.dart';
import 'package:the_blue_pocket/core/widgets/pill_bar.dart';
import 'package:the_blue_pocket/features/timetable/calendar_share.dart';
import 'package:the_blue_pocket/features/timetable/class_edit_screen.dart';
import 'package:the_blue_pocket/features/timetable/data/timetable_models.dart';
import 'package:the_blue_pocket/features/timetable/my_changes_screen.dart';
import 'package:the_blue_pocket/features/timetable/providers/timetable_overrides_provider.dart';
import 'package:the_blue_pocket/features/timetable/providers/timetable_providers.dart';
import 'package:the_blue_pocket/features/timetable/reminder_settings_screen.dart';
import 'package:the_blue_pocket/features/timetable/timetable_overrides.dart';
import 'package:the_blue_pocket/features/timetable/timetable_picker_screen.dart';
import 'package:the_blue_pocket/features/timetable/timetable_schedule.dart';
import 'package:the_blue_pocket/features/timetable/timetable_share_actions.dart';
import 'package:the_blue_pocket/features/timetable/widgets/class_tile.dart';
import 'package:the_blue_pocket/features/timetable/widgets/timetable_disclaimer.dart';
import 'package:the_blue_pocket/features/timetable/widgets/timetable_labels.dart';
import 'package:the_blue_pocket/l10n/locale_provider.dart';
import 'package:the_blue_pocket/shared/campus/time_provider.dart';

enum _MenuAction { share, importFile, calendar, change }

class TimetableScreen extends ConsumerStatefulWidget {
  const TimetableScreen({super.key});

  @override
  ConsumerState<TimetableScreen> createState() => _TimetableScreenState();
}

class _TimetableScreenState extends ConsumerState<TimetableScreen> {
  int _day = toCampusTime(DateTime.now()).weekday;

  /// Stops a quick double tap on the menu button from stacking two sheets.
  bool _menuOpen = false;

  /// Stops a second file picker opening while one is already up.
  bool _importing = false;

  Future<void> _import() async {
    if (_importing) return;
    _importing = true;
    try {
      await importTimetable(context);
    } finally {
      _importing = false;
    }
  }

  Future<void> _openMenu() async {
    if (_menuOpen) return;
    _menuOpen = true;
    try {
      final t = ref.read(translationProvider);
      final hasClasses =
          (ref.read(effectiveClassesProvider) ?? const []).isNotEmpty;
      final action = await showOptionSheet<_MenuAction>(
        context,
        title: t('timetable_more_options'),
        options: [
          SheetOption(
            value: _MenuAction.share,
            label: t('timetable_share_title'),
          ),
          SheetOption(
            value: _MenuAction.importFile,
            label: t('timetable_import_title'),
          ),
          if (hasClasses)
            SheetOption(
              value: _MenuAction.calendar,
              label: t('calendar_export_title'),
            ),
          SheetOption(
            value: _MenuAction.change,
            label: t('timetable_change_group'),
          ),
        ],
      );
      if (!mounted || action == null) return;
      switch (action) {
        case _MenuAction.share:
          await shareTimetable(context);
        case _MenuAction.importFile:
          await _import();
        case _MenuAction.calendar:
          // Read again: the classes may have changed while the sheet was open.
          final classes = ref.read(effectiveClassesProvider);
          if (classes == null || classes.isEmpty) return;
          await shareTimetableCalendar(context, classes: classes, t: t);
        case _MenuAction.change:
          _push(const TimetablePickerScreen());
      }
    } finally {
      _menuOpen = false;
    }
  }

  void _push(Widget screen) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));

  @override
  Widget build(BuildContext context) {
    final t = ref.watch(translationProvider);
    final selection = ref.watch(timetableSelectionProvider);
    final group = ref.watch(selectedGroupProvider);
    final classes = ref.watch(effectiveClassesProvider);
    final overrides = ref.watch(timetableOverridesProvider);
    final orphans = ref.watch(orphanedChangesProvider);
    final drifted = ref.watch(driftedChangesProvider);
    final summary = ref.watch(changeSummaryProvider);
    final hasEdits =
        selection != null &&
        !overrides.forSelection(selectionId(selection)).isEmpty;
    final now = campusClock(ref.watch(campusTimeProvider));
    final bottom = MediaQuery.of(context).padding.bottom + 30.0;

    return GlassScaffold(
      appBar: AppBar(
        title: Text(t('timetable_title')),
        centerTitle: true,
        actions: [
          if (group.value != null) ...[
            IconButton(
              tooltip: t('reminders_title'),
              icon: const Icon(Icons.notifications_outlined),
              onPressed: () => _push(const ReminderSettingsScreen()),
            ),
            // Rarely used actions live in a sheet of plain text rows.
            IconButton(
              tooltip: t('timetable_more_options'),
              icon: const Icon(Icons.more_vert),
              onPressed: _openMenu,
            ),
          ],
        ],
      ),
      body: SafeArea(
        bottom: false,
        child: group.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => _Message(
            title: t('timetable_load_error'),
            actionLabel: t('common_retry'),
            onAction: () => ref
              ..invalidate(timetableIndexProvider)
              ..invalidate(programmeGroupsProvider),
          ),
          data: (timetable) => timetable == null
              ? _Message(
                  title: selection == null
                      ? t('timetable_setup_title')
                      : t('timetable_stale_title'),
                  body: selection == null ? null : t('timetable_stale_body'),
                  actionLabel: t('timetable_choose_group'),
                  onAction: () => _push(const TimetablePickerScreen()),
                  secondaryLabel: t('timetable_import_title'),
                  onSecondary: _import,
                )
              : _DayView(
                  classes: classes ?? timetable.classes,
                  hasEdits: hasEdits,
                  orphanCount: orphans.count,
                  onDiscardOrphans: () => ref
                      .read(timetableOverridesProvider.notifier)
                      .discardOrphans(timetable.classes),
                  driftedCount: drifted.length,
                  onKeepDrifted: () => ref
                      .read(timetableOverridesProvider.notifier)
                      .keepDrifted(timetable.classes),
                  onUseOfficialDrifted: () => ref
                      .read(timetableOverridesProvider.notifier)
                      .useOfficialForDrifted(timetable.classes),
                  onAdd: (day) => _push(ClassEditScreen(initialDay: day)),
                  onEdit: (c) =>
                      _push(ClassEditScreen(entry: c, initialDay: c.day)),
                  changeCount: summary.count,
                  editedKeys: {for (final e in summary.edited) e.mine.key},
                  onOpenChanges: () => _push(const MyChangesScreen()),
                  now: now,
                  selectedDay: _day,
                  onDay: (day) => setState(() => _day = day),
                  bottomPadding: bottom,
                  t: t,
                ),
        ),
      ),
    );
  }
}

class _DayView extends StatelessWidget {
  final List<ClassEntry> classes;
  final bool hasEdits;
  final int orphanCount;
  final VoidCallback onDiscardOrphans;
  final int driftedCount;
  final VoidCallback onKeepDrifted;
  final VoidCallback onUseOfficialDrifted;
  final ValueChanged<int> onAdd;
  final ValueChanged<ClassEntry> onEdit;
  final int changeCount;
  final Set<String> editedKeys;
  final VoidCallback onOpenChanges;
  final DateTime now;
  final int selectedDay;
  final ValueChanged<int> onDay;
  final double bottomPadding;
  final Translate t;

  const _DayView({
    required this.classes,
    required this.hasEdits,
    required this.orphanCount,
    required this.onDiscardOrphans,
    required this.driftedCount,
    required this.onKeepDrifted,
    required this.onUseOfficialDrifted,
    required this.onAdd,
    required this.onEdit,
    required this.changeCount,
    required this.editedKeys,
    required this.onOpenChanges,
    required this.now,
    required this.selectedDay,
    required this.onDay,
    required this.bottomPadding,
    required this.t,
  });

  Widget _tile(ClassEntry c, bool inProgress) {
    final added = isUserKey(c.key);
    final edited = editedKeys.contains(c.key);
    return ClassTile(
      entry: c,
      t: t,
      highlighted: inProgress,
      onTap: () => onEdit(c),
      notes: [if (inProgress) t('timetable_card_now')],
      changeNote: added
          ? t('timetable_note_added')
          : edited
          ? t('timetable_note_edited')
          : null,
      changeIcon: added
          ? Icons.add_circle_outline
          : edited
          ? Icons.edit_outlined
          : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final days = [
      for (var d = 1; d <= 7; d++)
        if (d <= 5 || classes.any((c) => c.day == d)) d,
    ];
    final day = days.contains(selectedDay) ? selectedDay : days.first;
    final isToday = day == now.weekday;
    final minuteNow = now.hour * 60 + now.minute;
    final dayClasses = classesOnDay(classes, day);

    return Column(
      children: [
        PillBar<int>(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          selected: day,
          onSelected: onDay,
          options: [
            for (final d in days)
              PillOption(
                value: d,
                label: dayShortName(t, d),
                tooltip: dayName(t, d),
              ),
          ],
        ),
        Expanded(
          child: ListView(
            padding: EdgeInsets.fromLTRB(16, 8, 16, bottomPadding),
            children: [
              if (orphanCount > 0) ...[
                _ChangeNotice(
                  text: t('timetable_orphans', {'count': '$orphanCount'}),
                  actions: [
                    _NoticeAction(
                      t('timetable_orphans_discard'),
                      onDiscardOrphans,
                    ),
                  ],
                ),
                const SizedBox(height: 16),
              ],
              if (driftedCount > 0) ...[
                _ChangeNotice(
                  text: t('timetable_drifted', {'count': '$driftedCount'}),
                  actions: [
                    _NoticeAction(t('timetable_drifted_keep'), onKeepDrifted),
                    _NoticeAction(
                      t('timetable_drifted_official'),
                      onUseOfficialDrifted,
                    ),
                  ],
                ),
                const SizedBox(height: 16),
              ],
              Row(
                children: [
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        isToday
                            ? '${dayName(t, day)} · ${t('timetable_today')}'
                            : dayName(t, day),
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                  ),
                  IconButton.filledTonal(
                    tooltip: t('timetable_add_title'),
                    icon: const Icon(Icons.add),
                    onPressed: () => onAdd(day),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (dayClasses.isEmpty)
                Text(
                  t('timetable_no_classes_day'),
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                )
              else
                for (final c in dayClasses)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _tile(
                      c,
                      isToday && c.start <= minuteNow && minuteNow < c.end,
                    ),
                  ),
              if (!hasEdits && dayClasses.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    t('timetable_edit_hint'),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              if (changeCount > 0) ...[
                const SizedBox(height: 8),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton.icon(
                    onPressed: onOpenChanges,
                    icon: const Icon(Icons.compare_arrows),
                    label: Text(
                      t('timetable_changes_entry', {'count': '$changeCount'}),
                    ),
                  ),
                ),
              ],
              TimetableDisclaimer(t: t),
            ],
          ),
        ),
      ],
    );
  }
}

class _Message extends StatelessWidget {
  final String title;
  final String? body;
  final String actionLabel;
  final VoidCallback onAction;

  /// A quieter second choice under the main button.
  final String? secondaryLabel;
  final VoidCallback? onSecondary;

  const _Message({
    required this.title,
    this.body,
    required this.actionLabel,
    required this.onAction,
    this.secondaryLabel,
    this.onSecondary,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Semantics(
              header: true,
              child: Text(
                title,
                textAlign: TextAlign.center,
                style: theme.textTheme.titleLarge,
              ),
            ),
            if (body != null) ...[
              const SizedBox(height: 8),
              Text(
                body!,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
            const SizedBox(height: 20),
            FilledButton(onPressed: onAction, child: Text(actionLabel)),
            if (secondaryLabel != null && onSecondary != null) ...[
              const SizedBox(height: 8),
              TextButton(onPressed: onSecondary, child: Text(secondaryLabel!)),
            ],
          ],
        ),
      ),
    );
  }
}

class _NoticeAction {
  final String label;
  final VoidCallback onPressed;

  const _NoticeAction(this.label, this.onPressed);
}

/// A note about the person's own changes, with the ways to deal with it.
class _ChangeNotice extends StatelessWidget {
  final String text;
  final List<_NoticeAction> actions;

  const _ChangeNotice({required this.text, required this.actions});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GlassCard(
      enableBlur: false,
      borderRadius: 16,
      padding: const EdgeInsets.fromLTRB(16, 16, 8, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ExcludeSemantics(
                child: Icon(
                  Icons.info_outline,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(child: Text(text, style: theme.textTheme.bodyMedium)),
            ],
          ),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: Wrap(
              alignment: WrapAlignment.end,
              children: [
                for (final a in actions)
                  TextButton(onPressed: a.onPressed, child: Text(a.label)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
