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
import 'package:the_blue_pocket/l10n/locale_provider.dart';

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
      final t = ref.read(translationProvider);
      final notifier = ref.read(timetableOverridesProvider.notifier);
      final confirmed = await showGlassConfirmDialog(
        context,
        title: t('timetable_reset_all_title'),
        body: t('timetable_reset_all_body'),
        confirmLabel: t('reset_confirm'),
        cancelLabel: t('action_cancel'),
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
    final t = ref.read(translationProvider);
    final notifier = ref.read(timetableOverridesProvider.notifier);
    final messenger = ScaffoldMessenger.of(context);
    final scheme = Theme.of(context).colorScheme;
    await notifier.removeAdded(entry.key);
    showAppSnackBar(
      messenger,
      scheme,
      t('timetable_removed'),
      actionLabel: t('timetable_undo'),
      onAction: () => notifier.saveAdded(entry),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = ref.watch(translationProvider);
    final summary = ref.watch(changeSummaryProvider);
    final notifier = ref.read(timetableOverridesProvider.notifier);
    final bottom = MediaQuery.paddingOf(context).bottom + 24;

    Widget section(String key, int count, List<Widget> items) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeaderLabel(title: t(key, {'count': '$count'})),
        for (final item in items)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: item,
          ),
      ],
    );

    return GlassScaffold(
      appBar: AppBar(title: Text(t('timetable_changes_title'))),
      body: SafeArea(
        bottom: false,
        child: summary.isEmpty
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Text(
                    t('timetable_changes_empty'),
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
                    section('timetable_changes_edited', summary.edited.length, [
                      for (final change in summary.edited)
                        _EditedCard(
                          change: change,
                          t: t,
                          onReset: () =>
                              notifier.resetClass(change.official.key),
                        ),
                    ]),
                  if (summary.removed.isNotEmpty)
                    section(
                      'timetable_changes_removed',
                      summary.removed.length,
                      [
                        for (final c in summary.removed)
                          _ClassWithAction(
                            entry: c,
                            t: t,
                            actionLabel: t('timetable_changes_restore'),
                            icon: Icons.undo,
                            onAction: () => notifier.restore(c.key),
                          ),
                      ],
                    ),
                  if (summary.added.isNotEmpty)
                    section('timetable_changes_added', summary.added.length, [
                      for (final c in summary.added)
                        _ClassWithAction(
                          entry: c,
                          t: t,
                          actionLabel: t('timetable_delete'),
                          icon: Icons.delete_outline,
                          onAction: () => _removeAdded(c),
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) =>
                                  ClassEditScreen(entry: c, initialDay: c.day),
                            ),
                          ),
                        ),
                    ]),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: TextButton.icon(
                        onPressed: _resetAll,
                        icon: const Icon(Icons.restart_alt),
                        label: Text(t('timetable_reset_all')),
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
  final Translate t;

  const _ClassAction({
    required this.label,
    required this.className,
    required this.icon,
    required this.onPressed,
    required this.t,
  });

  @override
  Widget build(BuildContext context) => Align(
    alignment: AlignmentDirectional.centerStart,
    child: Semantics(
      button: true,
      onTap: onPressed,
      label: t('timetable_changes_action_for', {
        'action': label,
        'name': className,
      }),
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
  final Translate t;
  final String actionLabel;
  final IconData icon;
  final VoidCallback onAction;
  final VoidCallback? onTap;

  const _ClassWithAction({
    required this.entry,
    required this.t,
    required this.actionLabel,
    required this.icon,
    required this.onAction,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      ClassTile(entry: entry, t: t, onTap: onTap),
      _ClassAction(
        label: actionLabel,
        className: entry.name,
        icon: icon,
        onPressed: onAction,
        t: t,
      ),
    ],
  );
}

class _EditedCard extends StatelessWidget {
  final EditedClass change;
  final Translate t;
  final VoidCallback onReset;

  const _EditedCard({
    required this.change,
    required this.t,
    required this.onReset,
  });

  String _field(ClassField field) => switch (field) {
    ClassField.name => t('timetable_field_name'),
    ClassField.room => t('timetable_changes_room'),
    ClassField.day => t('timetable_field_day'),
    ClassField.time => t('timetable_changes_time'),
    ClassField.kind => t('timetable_field_type'),
  };

  /// How [field] reads on [c].
  String _value(BuildContext context, ClassField field, ClassEntry c) =>
      switch (field) {
        ClassField.name => c.name,
        ClassField.room => c.room ?? t('timetable_changes_no_room'),
        ClassField.day => dayName(t, c.day),
        ClassField.time => timeRange(context, c),
        ClassField.kind => kindName(t, c.kind),
      };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final mine = change.mine;
    final spoken = [
      mine.name,
      for (final f in change.fields)
        t('timetable_changes_compare', {
          'field': _field(f),
          'official': _value(context, f, change.official),
          'mine': _value(context, f, mine),
        }),
      if (change.officialChanged) t('timetable_changes_official_changed'),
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
                      _field(f),
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      t('timetable_changes_official_value', {
                        'value': _value(context, f, change.official),
                      }),
                      style: theme.textTheme.bodyMedium?.copyWith(color: muted),
                    ),
                    Text(
                      t('timetable_changes_yours_value', {
                        'value': _value(context, f, mine),
                      }),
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
                            t('timetable_changes_official_changed'),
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
            label: t('timetable_reset_class'),
            className: mine.name,
            icon: Icons.restart_alt,
            onPressed: onReset,
            t: t,
          ),
        ],
      ),
    );
  }
}
