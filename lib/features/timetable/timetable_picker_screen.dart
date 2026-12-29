import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:the_blue_pocket/core/widgets/glass/glass_scaffold.dart';
import 'package:the_blue_pocket/core/widgets/grouped_rows.dart';
import 'package:the_blue_pocket/features/timetable/data/timetable_models.dart';
import 'package:the_blue_pocket/features/timetable/providers/timetable_providers.dart';
import 'package:the_blue_pocket/features/timetable/timetable_schedule.dart';
import 'package:the_blue_pocket/features/timetable/timetable_selection_actions.dart';
import 'package:the_blue_pocket/features/timetable/widgets/class_tile.dart';
import 'package:the_blue_pocket/features/timetable/widgets/timetable_disclaimer.dart';
import 'package:the_blue_pocket/features/timetable/widgets/timetable_labels.dart';
import 'package:the_blue_pocket/l10n/l10n.dart';
import 'package:the_blue_pocket/l10n/locale_provider.dart';

/// Semester, then programme, then group, then a preview to confirm. The back
/// button steps back through them before leaving.
class TimetablePickerScreen extends ConsumerStatefulWidget {
  const TimetablePickerScreen({super.key});

  @override
  ConsumerState<TimetablePickerScreen> createState() =>
      _TimetablePickerScreenState();
}

class _TimetablePickerScreenState extends ConsumerState<TimetablePickerScreen> {
  final TextEditingController _queryController = TextEditingController();
  SemesterEntry? _semester;
  ProgrammeEntry? _programme;
  GroupTimetable? _group;
  String _query = '';
  bool _confirming = false;

  bool get _atStart => _semester == null;

  @override
  void dispose() {
    _queryController.dispose();
    super.dispose();
  }

  void _clearQuery() {
    _query = '';
    _queryController.clear();
  }

  void _back() => setState(() {
    if (_group != null) {
      _group = null;
    } else if (_programme != null) {
      _programme = null;
    } else {
      _semester = null;
      _clearQuery();
    }
  });

  Future<void> _apply(TimetableSelection selection) async {
    // A second tap would pop again and leave the timetable screen too.
    if (_confirming) return;
    _confirming = true;
    try {
      if (await chooseTimetable(context, selection) && mounted) {
        Navigator.of(context).pop();
      }
    } finally {
      _confirming = false;
    }
  }

  Future<void> _confirm() => _apply((
    semesterId: _semester!.id,
    programme: _programme!.code,
    groupId: _group!.id,
  ));

  @override
  Widget build(BuildContext context) {
    final t = ref.watch(translationProvider);
    final bottom = MediaQuery.of(context).padding.bottom;
    final title = _group != null
        ? t('timetable_picker_preview')
        : _programme != null
        ? t('timetable_picker_group')
        : _semester != null
        ? t('timetable_picker_programme')
        : t('timetable_picker_semester');

    return PopScope(
      canPop: _atStart,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: GlassScaffold(
        appBar: AppBar(title: Text(title), centerTitle: true),
        bottomNavigationBar: _group == null
            ? null
            : SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(52),
                    ),
                    onPressed: _confirm,
                    child: Text(t('timetable_picker_confirm')),
                  ),
                ),
              ),
        body: SafeArea(
          bottom: false,
          child: switch ((_group, _programme, _semester)) {
            (final group?, _, _) => _Preview(
              group: group,
              t: t,
              bottomPadding: bottom + 16,
            ),
            (_, final programme?, _) => _GroupList(
              programme: programme,
              t: t,
              bottomPadding: bottom + 30,
              onSelect: (g) => setState(() => _group = g),
            ),
            (_, _, final semester?) => _ProgrammeList(
              semester: semester,
              controller: _queryController,
              query: _query,
              t: t,
              bottomPadding: bottom + 30,
              onQueryChanged: (value) => setState(() => _query = value),
              onSelect: (p) => setState(() => _programme = p),
              onStartBlank: () => _apply(kBlankSelection),
            ),
            _ => _SemesterList(
              t: t,
              bottomPadding: bottom + 30,
              onSelect: (s) => setState(() {
                if (_semester?.id != s.id) _clearQuery();
                _semester = s;
              }),
              onStartBlank: () => _apply(kBlankSelection),
            ),
          },
        ),
      ),
    );
  }
}

class _SemesterList extends ConsumerWidget {
  final Translate t;
  final double bottomPadding;
  final ValueChanged<SemesterEntry> onSelect;
  final VoidCallback onStartBlank;

  const _SemesterList({
    required this.t,
    required this.bottomPadding,
    required this.onSelect,
    required this.onStartBlank,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ref
        .watch(timetableIndexProvider)
        .when(
          loading: () => const Center(child: CircularProgressIndicator()),
          // A blank timetable needs none of the bundled data, so it stays
          // available when that cannot be read.
          error: (_, _) => Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  child: _LoadError(
                    t: t,
                    onRetry: () => ref.invalidate(timetableIndexProvider),
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.only(bottom: bottomPadding),
                child: _StartBlankCard(t: t, onTap: onStartBlank),
              ),
            ],
          ),
          data: (index) => _PickerList(
            bottomPadding: bottomPadding,
            footer: _StartBlankCard(t: t, onTap: onStartBlank),
            rows: [
              for (final s in index.semesters)
                _PickerRow(
                  title: semesterLabel(context.l10n, s),
                  onTap: () => onSelect(s),
                ),
            ],
          ),
        );
  }
}

class _ProgrammeList extends StatelessWidget {
  final SemesterEntry semester;
  final TextEditingController controller;
  final String query;
  final Translate t;
  final double bottomPadding;
  final ValueChanged<String> onQueryChanged;
  final ValueChanged<ProgrammeEntry> onSelect;
  final VoidCallback onStartBlank;

  const _ProgrammeList({
    required this.semester,
    required this.controller,
    required this.query,
    required this.t,
    required this.bottomPadding,
    required this.onQueryChanged,
    required this.onSelect,
    required this.onStartBlank,
  });

  @override
  Widget build(BuildContext context) {
    final normalized = query.trim().toUpperCase();
    final programmes = [
      for (final p in semester.programmes)
        if (p.code.contains(normalized)) p,
    ];
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: TextField(
            controller: controller,
            textCapitalization: TextCapitalization.characters,
            textInputAction: TextInputAction.search,
            onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
            decoration: InputDecoration(
              labelText: t('timetable_picker_search'),
              prefixIcon: const Icon(Icons.search),
            ),
            onChanged: onQueryChanged,
          ),
        ),
        Expanded(
          child: programmes.isEmpty
              ? SingleChildScrollView(
                  padding: const EdgeInsets.all(32),
                  child: Column(
                    children: [
                      Text(
                        t('timetable_picker_no_results'),
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextButton(
                        onPressed: onStartBlank,
                        child: Text(t('timetable_blank_title')),
                      ),
                    ],
                  ),
                )
              : _PickerList(
                  bottomPadding: bottomPadding,
                  rows: [
                    for (final p in programmes)
                      _PickerRow(
                        title: p.code,
                        subtitle: t('timetable_picker_groups_count', {
                          'count': '${p.groups.length}',
                        }),
                        onTap: () => onSelect(p),
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}

class _GroupList extends ConsumerWidget {
  final ProgrammeEntry programme;
  final Translate t;
  final double bottomPadding;
  final ValueChanged<GroupTimetable> onSelect;

  const _GroupList({
    required this.programme,
    required this.t,
    required this.bottomPadding,
    required this.onSelect,
  });

  /// The first few subjects, enough to recognise a group by.
  static String _subjectSummary(GroupTimetable group) =>
      {for (final c in group.classes) c.code.isEmpty ? c.name : c.code}
          .take(3)
          .join(', ');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ref
        .watch(programmeGroupsProvider(programme.file))
        .when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => _LoadError(
            t: t,
            onRetry: () =>
                ref.invalidate(programmeGroupsProvider(programme.file)),
          ),
          data: (groups) => _PickerList(
            bottomPadding: bottomPadding,
            rows: [
              for (final g in groups)
                _PickerRow(
                  title: g.label,
                  subtitle: t('timetable_picker_group_summary', {
                    'count': '${g.classes.length}',
                    'subjects': _subjectSummary(g),
                  }),
                  onTap: () => onSelect(g),
                ),
            ],
          ),
        );
  }
}

class _PickerRow {
  final String title;
  final String? subtitle;
  final VoidCallback onTap;

  const _PickerRow({required this.title, this.subtitle, required this.onTap});
}

class _PickerList extends StatelessWidget {
  final List<_PickerRow> rows;
  final double bottomPadding;

  /// Below the list, for a choice that is not one of the rows.
  final Widget? footer;

  const _PickerList({
    required this.rows,
    required this.bottomPadding,
    this.footer,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: EdgeInsets.only(top: 8, bottom: bottomPadding),
      children: [
        GroupedCard(
          child: Column(
            children: [
              for (var i = 0; i < rows.length; i++) ...[
                if (i > 0)
                  Divider(
                    height: 1,
                    indent: 16,
                    color: Theme.of(context).colorScheme.outlineVariant
                        .withValues(alpha: 0.2),
                  ),
                ListTile(
                  title: Text(rows[i].title),
                  subtitle: rows[i].subtitle == null
                      ? null
                      : Text(rows[i].subtitle!),
                  trailing: const ExcludeSemantics(
                    child: Icon(Icons.chevron_right),
                  ),
                  onTap: rows[i].onTap,
                ),
              ],
            ],
          ),
        ),
        ?footer,
      ],
    );
  }
}

/// For a student whose group is not listed: only their own classes.
class _StartBlankCard extends StatelessWidget {
  final Translate t;
  final VoidCallback onTap;

  const _StartBlankCard({required this.t, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: GroupedCard(
        child: ListTile(
          leading: const ExcludeSemantics(
            child: Icon(Icons.add_circle_outline),
          ),
          title: Text(t('timetable_blank_title')),
          subtitle: Text(t('timetable_blank_desc')),
          trailing: const ExcludeSemantics(child: Icon(Icons.chevron_right)),
          onTap: onTap,
        ),
      ),
    );
  }
}

class _Preview extends StatelessWidget {
  final GroupTimetable group;
  final Translate t;
  final double bottomPadding;

  const _Preview({
    required this.group,
    required this.t,
    required this.bottomPadding,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      padding: EdgeInsets.fromLTRB(16, 8, 16, bottomPadding),
      children: [
        Semantics(
          header: true,
          child: Text(group.label, style: theme.textTheme.titleLarge),
        ),
        for (var day = 1; day <= 7; day++) ...[
          if (group.classes.any((c) => c.day == day)) ...[
            const SizedBox(height: 16),
            Semantics(
              header: true,
              child: Text(
                dayName(context.l10n, day),
                style: theme.textTheme.titleMedium,
              ),
            ),
            const SizedBox(height: 8),
            for (final c in classesOnDay(group.classes, day))
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: ClassTile(entry: c),
              ),
          ],
        ],
        TimetableDisclaimer(t: t),
      ],
    );
  }
}

class _LoadError extends StatelessWidget {
  final Translate t;
  final VoidCallback onRetry;

  const _LoadError({required this.t, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(t('timetable_load_error')),
          const SizedBox(height: 12),
          FilledButton(onPressed: onRetry, child: Text(t('common_retry'))),
        ],
      ),
    );
  }
}
