import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:the_blue_pocket/core/widgets/glass/glass_card.dart';
import 'package:the_blue_pocket/core/widgets/glass/glass_overlays.dart';
import 'package:the_blue_pocket/core/widgets/glass/glass_scaffold.dart';
import 'package:the_blue_pocket/core/widgets/glass/option_sheet.dart';
import 'package:the_blue_pocket/core/widgets/pill_bar.dart';
import 'package:the_blue_pocket/features/timetable/calendar_add.dart';
import 'package:the_blue_pocket/features/timetable/class_edit_screen.dart';
import 'package:the_blue_pocket/features/timetable/data/timetable_models.dart';
import 'package:the_blue_pocket/features/timetable/my_changes_screen.dart';
import 'package:the_blue_pocket/features/timetable/providers/reminder_providers.dart';
import 'package:the_blue_pocket/features/timetable/providers/timetable_overrides_provider.dart';
import 'package:the_blue_pocket/features/timetable/providers/timetable_providers.dart';
import 'package:the_blue_pocket/features/timetable/reminder_settings_screen.dart';
import 'package:the_blue_pocket/features/timetable/timetable_overrides.dart';
import 'package:the_blue_pocket/features/timetable/timetable_picker_screen.dart';
import 'package:the_blue_pocket/features/timetable/timetable_schedule.dart';
import 'package:the_blue_pocket/features/timetable/timetable_selection_actions.dart';
import 'package:the_blue_pocket/features/timetable/timetable_share_actions.dart';
import 'package:the_blue_pocket/features/timetable/widgets/class_tile.dart';
import 'package:the_blue_pocket/features/timetable/widgets/timetable_disclaimer.dart';
import 'package:the_blue_pocket/features/timetable/widgets/timetable_labels.dart';
import 'package:the_blue_pocket/l10n/l10n.dart';
import 'package:the_blue_pocket/shared/campus/time_provider.dart';

/// What the share button offers: everything that sends the timetable out.
enum _ShareAction { send, calendar, save }

/// What the ⋮ button offers: bringing one in, and changing the group.
enum _MoreAction { importFile, change }

class TimetableScreen extends ConsumerStatefulWidget {
  const TimetableScreen({super.key});

  @override
  ConsumerState<TimetableScreen> createState() => _TimetableScreenState();
}

class _TimetableScreenState extends ConsumerState<TimetableScreen> {
  /// Null until the person picks a day, so the screen follows the campus clock.
  int? _day;

  /// Stops a quick double tap on a button from stacking two sheets, and a
  /// second sheet from opening while an action from the first still runs.
  bool _sheetOpen = false;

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

  Future<void> _withSheet(Future<void> Function() body) async {
    if (_sheetOpen) return;
    _sheetOpen = true;
    try {
      await body();
    } finally {
      _sheetOpen = false;
    }
  }

  Future<void> _openShareSheet() => _withSheet(() async {
    final l10n = ref.read(l10nProvider);
    final hasClasses =
        (ref.read(effectiveClassesProvider) ?? const []).isNotEmpty;
    final action = await showOptionSheet<_ShareAction>(
      context,
      title: l10n.timetable_share_title,
      options: [
        SheetOption(
          value: _ShareAction.send,
          label: l10n.timetable_share_send,
          subtitle: l10n.timetable_share_send_desc,
        ),
        if (hasClasses)
          SheetOption(
            value: _ShareAction.calendar,
            label: l10n.calendar_export_title,
            subtitle: l10n.calendar_export_desc,
          ),
        SheetOption(
          value: _ShareAction.save,
          label: l10n.timetable_save_title,
          subtitle: l10n.timetable_save_desc,
        ),
      ],
    );
    if (!mounted || action == null) return;
    switch (action) {
      case _ShareAction.send:
        await shareTimetable(context);
      case _ShareAction.calendar:
        // Read again: the classes may have changed while the sheet was open.
        final classes = ref.read(effectiveClassesProvider);
        if (classes == null || classes.isEmpty) return;
        await addTimetableToCalendar(context, classes: classes, l10n: l10n);
      case _ShareAction.save:
        await saveTimetable(context);
    }
  });

  Future<void> _openMoreSheet() => _withSheet(() async {
    final l10n = ref.read(l10nProvider);
    final action = await showOptionSheet<_MoreAction>(
      context,
      title: l10n.timetable_more_options,
      options: [
        SheetOption(
          value: _MoreAction.importFile,
          label: l10n.timetable_import_title,
          subtitle: l10n.timetable_import_desc,
        ),
        SheetOption(
          value: _MoreAction.change,
          label: l10n.timetable_change_group,
          subtitle: l10n.timetable_change_desc,
        ),
      ],
    );
    if (!mounted || action == null) return;
    switch (action) {
      case _MoreAction.importFile:
        await _import();
      case _MoreAction.change:
        _push(const TimetablePickerScreen());
    }
  });

  Future<void> _confirmDiscardOrphans(List<ClassEntry> official, int count) =>
      _withSheet(() async {
        final l10n = ref.read(l10nProvider);
        final confirmed = await showGlassConfirmDialog(
          context,
          title: l10n.timetable_orphans_discard_title,
          body: l10n.timetable_orphans_discard_body('$count'),
          confirmLabel: l10n.timetable_orphans_discard,
          cancelLabel: l10n.action_cancel,
          destructive: true,
        );
        if (!confirmed || !mounted) return;
        await ref
            .read(timetableOverridesProvider.notifier)
            .discardOrphans(official);
      });

  Future<void> _confirmUseOfficialDrifted(
    List<ClassEntry> official,
    int count,
  ) => _withSheet(() async {
    final l10n = ref.read(l10nProvider);
    final confirmed = await showGlassConfirmDialog(
      context,
      title: l10n.timetable_drifted_official_title,
      body: l10n.timetable_drifted_official_body('$count'),
      confirmLabel: l10n.timetable_drifted_official,
      cancelLabel: l10n.action_cancel,
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    await ref
        .read(timetableOverridesProvider.notifier)
        .useOfficialForDrifted(official);
  });

  void _push(Widget screen) =>
      Navigator.of(context)
          .push(MaterialPageRoute<void>(builder: (_) => screen));

  Future<void> _startBlank() => _withSheet(() async {
    await chooseTimetable(context, kBlankSelection);
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final selection = ref.watch(timetableSelectionProvider);
    final group = ref.watch(selectedGroupProvider);
    final classes = ref.watch(effectiveClassesProvider);
    final overrides = ref.watch(timetableOverridesProvider);
    final orphans = ref.watch(orphanedChangesProvider);
    final drifted = ref.watch(driftedChangesProvider);
    final summary = ref.watch(changeSummaryProvider);
    final remindersOn = ref.watch(
      reminderPrefsProvider.select((p) => p.enabled),
    );
    // A blank timetable is all the person's own, so there is nothing to compare
    // with an official one.
    final isBlank = isBlankSelection(selection);
    final hasEdits =
        selection != null &&
        !isBlank &&
        !overrides.forSelection(selectionId(selection)).isEmpty;
    final now = campusClock(ref.watch(campusTimeProvider));
    final bottom = MediaQuery.of(context).padding.bottom + 30.0;

    return GlassScaffold(
      appBar: AppBar(
        title: Text(l10n.timetable_title),
        centerTitle: true,
        actions: [
          if (group.value != null) ...[
            IconButton(
              tooltip: l10n.reminders_title,
              icon: Icon(
                remindersOn
                    ? Icons.notifications_active_outlined
                    : Icons.notifications_outlined,
              ),
              onPressed: () => _push(const ReminderSettingsScreen()),
            ),
            IconButton(
              tooltip: l10n.timetable_share_title,
              icon: Icon(Icons.adaptive.share),
              onPressed: _openShareSheet,
            ),
            IconButton(
              tooltip: l10n.timetable_more_options,
              icon: const Icon(Icons.more_vert),
              onPressed: _openMoreSheet,
            ),
          ],
        ],
      ),
      body: SafeArea(
        bottom: false,
        child: group.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => _Message(
            title: l10n.timetable_load_error,
            actionLabel: l10n.common_retry,
            onAction: () => ref
              ..invalidate(timetableIndexProvider)
              ..invalidate(programmeGroupsProvider),
            secondary: [
              (label: l10n.timetable_import_title, onTap: _import),
              (label: l10n.timetable_blank_title, onTap: _startBlank),
            ],
          ),
          data: (timetable) => timetable == null
              ? _Message(
                  title: selection == null
                      ? l10n.timetable_setup_title
                      : l10n.timetable_stale_title,
                  body: selection == null ? null : l10n.timetable_stale_body,
                  actionLabel: l10n.timetable_choose_group,
                  onAction: () => _push(const TimetablePickerScreen()),
                  secondary: [
                    (label: l10n.timetable_import_title, onTap: _import),
                    (label: l10n.timetable_blank_title, onTap: _startBlank),
                  ],
                )
              : _DayView(
                  classes: classes ?? timetable.classes,
                  hasEdits: hasEdits,
                  isBlank: isBlank,
                  orphanCount: orphans.count,
                  onDiscardOrphans: () =>
                      _confirmDiscardOrphans(timetable.classes, orphans.count),
                  driftedCount: drifted.length,
                  onKeepDrifted: () => ref
                      .read(timetableOverridesProvider.notifier)
                      .keepDrifted(timetable.classes),
                  onUseOfficialDrifted: () => _confirmUseOfficialDrifted(
                    timetable.classes,
                    drifted.length,
                  ),
                  onAdd: (day) => _push(ClassEditScreen(initialDay: day)),
                  onImport: _import,
                  onEdit: (c) =>
                      _push(ClassEditScreen(entry: c, initialDay: c.day)),
                  changeCount: isBlank ? 0 : summary.count,
                  editedKeys: {for (final e in summary.edited) e.mine.key},
                  onOpenChanges: () => _push(const MyChangesScreen()),
                  now: now,
                  selectedDay: _day ?? now.weekday,
                  onDay: (day) => setState(() => _day = day),
                  bottomPadding: bottom,
                ),
        ),
      ),
    );
  }
}

class _DayView extends StatelessWidget {
  final List<ClassEntry> classes;
  final bool hasEdits;

  /// The person's own timetable, with no official group behind it.
  final bool isBlank;
  final int orphanCount;
  final VoidCallback onDiscardOrphans;
  final int driftedCount;
  final VoidCallback onKeepDrifted;
  final VoidCallback onUseOfficialDrifted;
  final ValueChanged<int> onAdd;
  final VoidCallback onImport;
  final ValueChanged<ClassEntry> onEdit;
  final int changeCount;
  final Set<String> editedKeys;
  final VoidCallback onOpenChanges;
  final DateTime now;
  final int selectedDay;
  final ValueChanged<int> onDay;
  final double bottomPadding;

  const _DayView({
    required this.classes,
    required this.hasEdits,
    required this.isBlank,
    required this.orphanCount,
    required this.onDiscardOrphans,
    required this.driftedCount,
    required this.onKeepDrifted,
    required this.onUseOfficialDrifted,
    required this.onAdd,
    required this.onImport,
    required this.onEdit,
    required this.changeCount,
    required this.editedKeys,
    required this.onOpenChanges,
    required this.now,
    required this.selectedDay,
    required this.onDay,
    required this.bottomPadding,
  });

  Widget _tile(AppLocalizations l10n, ClassEntry c, bool inProgress) {
    // Every class of a blank timetable is the person's own.
    final added = isUserKey(c.key) && !isBlank;
    final edited = editedKeys.contains(c.key);
    return ClassTile(
      entry: c,
      highlighted: inProgress,
      onTap: () => onEdit(c),
      notes: [if (inProgress) l10n.timetable_card_now],
      changeNote: added
          ? l10n.timetable_note_added
          : edited
          ? l10n.timetable_note_edited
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
    final l10n = context.l10n;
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
                label: dayShortName(context.l10n, d),
                tooltip: dayName(context.l10n, d),
              ),
          ],
        ),
        Expanded(
          child: ListView(
            padding: EdgeInsets.fromLTRB(16, 8, 16, bottomPadding),
            children: [
              if (orphanCount > 0) ...[
                _ChangeNotice(
                  text: l10n.timetable_orphans('$orphanCount'),
                  actions: [
                    _NoticeAction(
                      l10n.timetable_orphans_discard,
                      onDiscardOrphans,
                    ),
                  ],
                ),
                const SizedBox(height: 16),
              ],
              if (driftedCount > 0) ...[
                _ChangeNotice(
                  text: l10n.timetable_drifted('$driftedCount'),
                  actions: [
                    _NoticeAction(l10n.timetable_drifted_keep, onKeepDrifted),
                    _NoticeAction(
                      l10n.timetable_drifted_official,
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
                            ? '${dayName(context.l10n, day)} · ${l10n.timetable_today}'
                            : dayName(context.l10n, day),
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                  ),
                  IconButton.filledTonal(
                    tooltip: l10n.timetable_add_title,
                    icon: const Icon(Icons.add),
                    onPressed: () => onAdd(day),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (dayClasses.isEmpty && isBlank && classes.isEmpty)
                _BlankEmpty(onAdd: () => onAdd(day), onImport: onImport)
              else if (dayClasses.isEmpty)
                Text(
                  l10n.timetable_no_classes_day,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                )
              else
                for (final c in dayClasses)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _tile(
                      l10n,
                      c,
                      isToday && c.start <= minuteNow && minuteNow < c.end,
                    ),
                  ),
              if (!hasEdits && dayClasses.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    l10n.timetable_edit_hint,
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
                    label: Text(l10n.timetable_changes_entry('$changeCount')),
                  ),
                ),
              ],
              // A timetable the person made is not "based on the official one".
              if (!isBlank) const TimetableDisclaimer(),
            ],
          ),
        ),
      ],
    );
  }
}

/// A blank timetable with nothing in it yet.
class _BlankEmpty extends StatelessWidget {
  final VoidCallback onAdd;
  final VoidCallback onImport;

  const _BlankEmpty({required this.onAdd, required this.onImport});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Column(
        children: [
          Text(
            l10n.timetable_blank_empty_title,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Text(
            l10n.timetable_blank_empty_body,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: onAdd,
            icon: const Icon(Icons.add),
            label: Text(l10n.timetable_add_title),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: onImport,
            child: Text(l10n.timetable_import_title),
          ),
        ],
      ),
    );
  }
}

class _Message extends StatelessWidget {
  final String title;
  final String? body;
  final String actionLabel;
  final VoidCallback onAction;

  /// Quieter choices under the main button.
  final List<({String label, VoidCallback onTap})> secondary;

  const _Message({
    required this.title,
    this.body,
    required this.actionLabel,
    required this.onAction,
    this.secondary = const [],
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
            for (final choice in secondary) ...[
              const SizedBox(height: 8),
              TextButton(onPressed: choice.onTap, child: Text(choice.label)),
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
