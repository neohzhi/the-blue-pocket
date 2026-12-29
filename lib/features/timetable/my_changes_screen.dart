import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:the_blue_pocket/core/widgets/app_snack_bar.dart';
import 'package:the_blue_pocket/core/widgets/glass/glass_card.dart';
import 'package:the_blue_pocket/core/widgets/glass/glass_overlays.dart';
import 'package:the_blue_pocket/core/widgets/glass/glass_scaffold.dart';
import 'package:the_blue_pocket/core/widgets/grouped_rows.dart';
import 'package:the_blue_pocket/features/timetable/class_edit_screen.dart';
import 'package:the_blue_pocket/features/timetable/data/timetable_models.dart';
import 'package:the_blue_pocket/features/timetable/providers/timetable_overrides_provider.dart';
import 'package:the_blue_pocket/features/timetable/timetable_overrides.dart';
import 'package:the_blue_pocket/features/timetable/widgets/class_tile.dart';
import 'package:the_blue_pocket/features/timetable/widgets/timetable_labels.dart';
import 'package:the_blue_pocket/l10n/l10n.dart';

/// Everything the person changed in their timetable, next to the official
/// version, with a way to undo each change.
class MyChangesScreen extends ConsumerStatefulWidget {
  const MyChangesScreen({super.key});

  @override
  ConsumerState<MyChangesScreen> createState() => _MyChangesScreenState();
}

class _MyChangesScreenState extends ConsumerState<MyChangesScreen> {
  bool _resetting = false;

  Future<void> _resetAll() async {
    if (_resetting) return;
    _resetting = true;
    try {
      final l10n = ref.read(l10nProvider);
      final notifier = ref.read(timetableOverridesProvider.notifier);
      final confirmed = await showGlassConfirmDialog(
        context,
        title: l10n.timetable_reset_all_title,
        body: l10n.timetable_reset_all_body,
        confirmLabel: l10n.reset_confirm,
        cancelLabel: l10n.action_cancel,
        destructive: true,
      );
      if (!confirmed) return;
      await notifier.clear();
      if (mounted) Navigator.of(context).pop();
    } finally {
      _resetting = false;
    }
  }

  Future<void> _removeAdded(ClassEntry entry) async {
    final l10n = ref.read(l10nProvider);
    final notifier = ref.read(timetableOverridesProvider.notifier);
    final messenger = ScaffoldMessenger.of(context);
    final scheme = Theme.of(context).colorScheme;
    await notifier.removeAdded(entry.key);
    showAppSnackBar(
      messenger,
      scheme,
      l10n.timetable_removed,
      actionLabel: l10n.timetable_undo,
      onAction: () => notifier.saveAdded(entry),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final summary = ref.watch(changeSummaryProvider);
    final notifier = ref.read(timetableOverridesProvider.notifier);
    final bottom = MediaQuery.paddingOf(context).bottom + 24;

    Widget section(String title, List<Widget> items) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeaderLabel(title: title),
        for (final item in items)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: item,
          ),
      ],
    );

    return GlassScaffold(
      appBar: AppBar(title: Text(l10n.timetable_changes_title)),
      body: SafeArea(
        bottom: false,
        child: summary.isEmpty
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Text(
                    l10n.timetable_changes_empty,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              )
            : ListView(
                padding: EdgeInsets.only(top: 8, bottom: bottom),
                children: [
                  if (summary.edited.isNotEmpty)
                    section(
                      l10n.timetable_changes_edited('${summary.edited.length}'),
                      [
                        for (final change in summary.edited)
                          _EditedCard(
                            change: change,
                            onReset: () =>
                                notifier.resetClass(change.official.key),
                          ),
                      ],
                    ),
                  if (summary.removed.isNotEmpty)
                    section(
                      l10n.timetable_changes_removed(
                        '${summary.removed.length}',
                      ),
                      [
                        for (final c in summary.removed)
                          _ClassWithAction(
                            entry: c,
                            actionLabel: l10n.timetable_changes_restore,
                            icon: Icons.undo,
                            onAction: () => notifier.restore(c.key),
                          ),
                      ],
                    ),
                  if (summary.added.isNotEmpty)
                    section(
                      l10n.timetable_changes_added('${summary.added.length}'),
                      [
                        for (final c in summary.added)
                          _ClassWithAction(
                            entry: c,
                            actionLabel: l10n.timetable_delete,
                            icon: Icons.delete_outline,
                            onAction: () => _removeAdded(c),
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => ClassEditScreen(
                                  entry: c,
                                  initialDay: c.day,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: TextButton.icon(
                        onPressed: _resetAll,
                        icon: const Icon(Icons.restart_alt),
                        label: Text(l10n.timetable_reset_all),
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

/// A text button whose spoken label also names the class it acts on, since
/// several "Restore" or "Reset" buttons sit on one screen.
class _ClassAction extends StatelessWidget {
  final String label;
  final String className;
  final IconData icon;
  final VoidCallback onPressed;

  const _ClassAction({
    required this.label,
    required this.className,
    required this.icon,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) => Align(
    alignment: AlignmentDirectional.centerStart,
    child: Semantics(
      button: true,
      onTap: onPressed,
      label: context.l10n.timetable_changes_action_for(label, className),
      excludeSemantics: true,
      child: TextButton.icon(
        onPressed: onPressed,
        icon: Icon(icon),
        label: Text(label),
      ),
    ),
  );
}

class _ClassWithAction extends StatelessWidget {
  final ClassEntry entry;
  final String actionLabel;
  final IconData icon;
  final VoidCallback onAction;
  final VoidCallback? onTap;

  const _ClassWithAction({
    required this.entry,
    required this.actionLabel,
    required this.icon,
    required this.onAction,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      ClassTile(entry: entry, onTap: onTap),
      _ClassAction(
        label: actionLabel,
        className: entry.name,
        icon: icon,
        onPressed: onAction,
      ),
    ],
  );
}

class _EditedCard extends StatelessWidget {
  final EditedClass change;
  final VoidCallback onReset;

  const _EditedCard({required this.change, required this.onReset});

  String _field(AppLocalizations l10n, ClassField field) => switch (field) {
    ClassField.name => l10n.timetable_field_name,
    ClassField.room => l10n.timetable_changes_room,
    ClassField.day => l10n.timetable_field_day,
    ClassField.time => l10n.timetable_changes_time,
    ClassField.kind => l10n.timetable_field_type,
  };

  /// How [field] reads on [c].
  String _value(
    BuildContext context,
    AppLocalizations l10n,
    ClassField field,
    ClassEntry c,
  ) => switch (field) {
    ClassField.name => c.name,
    ClassField.room => c.room ?? l10n.timetable_changes_no_room,
    ClassField.day => dayName(l10n, c.day),
    ClassField.time => timeRange(context, c),
    ClassField.kind => kindName(l10n, c.kind),
  };

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final mine = change.mine;
    final spoken = [
      mine.name,
      for (final f in change.fields)
        l10n.timetable_changes_compare(
          _field(l10n, f),
          _value(context, l10n, f, mine),
          _value(context, l10n, f, change.official),
        ),
      if (change.officialChanged) l10n.timetable_changes_official_changed,
    ].join('. ');

    return GlassCard(
      enableBlur: false,
      borderRadius: 16,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // One spoken summary instead of a dozen fragments.
          Semantics(
            container: true,
            label: spoken,
            child: ExcludeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    mine.name,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  for (final f in change.fields) ...[
                    const SizedBox(height: 10),
                    Text(
                      _field(l10n, f),
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      l10n.timetable_changes_official_value(
                        _value(context, l10n, f, change.official),
                      ),
                      style: theme.textTheme.bodyMedium?.copyWith(color: muted),
                    ),
                    Text(
                      l10n.timetable_changes_yours_value(
                        _value(context, l10n, f, mine),
                      ),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                  if (change.officialChanged) ...[
                    const SizedBox(height: 10),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.info_outline, size: 16, color: muted),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            l10n.timetable_changes_official_changed,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: muted,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 4),
          _ClassAction(
            label: l10n.timetable_reset_class,
            className: mine.name,
            icon: Icons.restart_alt,
            onPressed: onReset,
          ),
        ],
      ),
    );
  }
}
