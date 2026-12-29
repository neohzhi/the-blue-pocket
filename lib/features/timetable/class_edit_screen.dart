import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:the_blue_pocket/core/theme/uni_map_accents.dart';
import 'package:the_blue_pocket/core/widgets/app_snack_bar.dart';
import 'package:the_blue_pocket/core/widgets/glass/glass_scaffold.dart';
import 'package:the_blue_pocket/core/widgets/glass/option_sheet.dart';
import 'package:the_blue_pocket/core/widgets/grouped_rows.dart';
import 'package:the_blue_pocket/core/widgets/selector_row.dart';
import 'package:the_blue_pocket/features/timetable/data/timetable_models.dart';
import 'package:the_blue_pocket/features/timetable/providers/timetable_overrides_provider.dart';
import 'package:the_blue_pocket/features/timetable/providers/timetable_providers.dart';
import 'package:the_blue_pocket/features/timetable/timetable_overrides.dart';
import 'package:the_blue_pocket/features/timetable/timetable_share.dart'
    show kMaxNameLength, kMaxRoomLength;
import 'package:the_blue_pocket/features/timetable/widgets/timetable_labels.dart';
import 'package:the_blue_pocket/l10n/l10n.dart';
import 'package:the_blue_pocket/l10n/locale_provider.dart';
import 'package:the_blue_pocket/shared/campus/time_format.dart';

/// Edits one class, or adds a new one when [entry] is null. Changes are kept
/// apart from the official timetable and can be undone.
class ClassEditScreen extends ConsumerStatefulWidget {
  final ClassEntry? entry;

  /// Day preselected when adding.
  final int initialDay;

  const ClassEditScreen({super.key, this.entry, this.initialDay = 1});

  @override
  ConsumerState<ClassEditScreen> createState() => _ClassEditScreenState();
}

class _ClassEditScreenState extends ConsumerState<ClassEditScreen> {
  static const _defaultStart = 8 * 60;
  static const _defaultLength = 110;

  late final _name = TextEditingController(text: widget.entry?.name);
  late final _room = TextEditingController(text: widget.entry?.room);
  late int _day = widget.entry?.day ?? widget.initialDay;
  late int _start = widget.entry?.start ?? _defaultStart;
  late int _end = widget.entry?.end ?? _defaultStart + _defaultLength;
  late ClassKind _kind = widget.entry?.kind ?? ClassKind.lecture;
  bool _nameError = false;
  bool _timeError = false;
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _room.dispose();
    super.dispose();
  }

  /// Releases the keyboard. Done before a dialog opens, because Flutter gives
  /// focus back to the last text box when the dialog closes, which would bring
  /// the keyboard straight back.
  void _unfocus() => FocusManager.instance.primaryFocus?.unfocus();

  String? get _roomOrNull {
    final room = _room.text.trim();
    return room.isEmpty ? null : room;
  }

  Future<void> _pickDay() async {
    _unfocus();
    final l10n = ref.read(l10nProvider);
    final picked = await showOptionSheet<int>(
      context,
      title: l10n.timetable_field_day,
      selected: _day,
      options: [
        for (var d = 1; d <= 7; d++)
          SheetOption(value: d, label: dayName(l10n, d)),
      ],
    );
    if (picked != null && mounted) setState(() => _day = picked);
  }

  Future<void> _pickKind() async {
    _unfocus();
    final l10n = ref.read(l10nProvider);
    final picked = await showOptionSheet<ClassKind>(
      context,
      title: l10n.timetable_field_type,
      selected: _kind,
      options: [
        for (final k in ClassKind.values)
          SheetOption(value: k, label: kindName(l10n, k)),
      ],
    );
    if (picked != null && mounted) setState(() => _kind = picked);
  }

  Future<void> _pickTime({required bool start}) async {
    _unfocus();
    final picked = await showTimePicker(
      context: context,
      initialTime: minutesToTimeOfDay(start ? _start : _end),
    );
    if (picked == null || !mounted) return;
    final minutes = picked.hour * 60 + picked.minute;
    setState(() {
      if (start) {
        final length = _end - _start;
        _start = minutes;
        // Moving the start keeps the class as long as it was (up to 24:00).
        if (length > 0) _end = (minutes + length).clamp(0, 24 * 60);
      } else {
        // Picking 00:00 as the end of a class after midnight means 24:00.
        _end = minutes == 0 && _start > 0 ? 24 * 60 : minutes;
      }
      _timeError = false;
    });
  }

  /// Runs one action at a time. A second tap while the first is still saving
  /// would add the class twice (each add gets its own key) and pop a screen
  /// too many.
  Future<void> _once(Future<void> Function() action) async {
    if (_busy) return;
    _busy = true;
    try {
      await action();
    } finally {
      _busy = false;
    }
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    setState(() {
      _nameError = name.isEmpty;
      _timeError = _end <= _start;
    });
    if (_nameError || _timeError) return;

    final overrides = ref.read(timetableOverridesProvider.notifier);
    final existing = widget.entry;
    if (existing == null) {
      await overrides.saveAdded(
        ClassEntry(
          key: '$kUserKeyPrefix${DateTime.now().microsecondsSinceEpoch}',
          day: _day,
          start: _start,
          end: _end,
          code: '',
          name: name,
          kind: _kind,
          room: _roomOrNull,
        ),
      );
    } else {
      final edited = existing.withDetails(
        name: name,
        room: _roomOrNull,
        day: _day,
        start: _start,
        end: _end,
        kind: _kind,
      );
      if (isUserKey(existing.key)) {
        await overrides.saveAdded(edited);
      } else {
        final official = ref
            .read(selectedGroupProvider)
            .value
            ?.classes
            .where((c) => c.key == existing.key)
            .firstOrNull;
        if (official != null) await overrides.saveEdit(official, edited);
      }
    }
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _remove() async {
    final existing = widget.entry;
    if (existing == null) return;
    final t = ref.read(translationProvider);
    final overrides = ref.read(timetableOverridesProvider.notifier);
    final messenger = ScaffoldMessenger.of(context);
    final scheme = Theme.of(context).colorScheme;
    final added = isUserKey(existing.key);
    await (added
        ? overrides.removeAdded(existing.key)
        : overrides.hide(existing.key));
    if (!mounted) return;
    Navigator.of(context).pop();
    showAppSnackBar(
      messenger,
      scheme,
      t('timetable_removed'),
      actionLabel: t('timetable_undo'),
      onAction: () => added
          ? overrides.saveAdded(existing)
          : overrides.restore(existing.key),
    );
  }

  Future<void> _resetToOfficial() async {
    final existing = widget.entry;
    if (existing == null) return;
    await ref
        .read(timetableOverridesProvider.notifier)
        .resetClass(existing.key);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final t = ref.watch(translationProvider);
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final existing = widget.entry;
    final canReset =
        existing != null &&
        !isUserKey(existing.key) &&
        ref
            .watch(changeSummaryProvider)
            .edited
            .any((e) => e.official.key == existing.key);
    final candidate = ClassEntry(
      key: existing?.key ?? '${kUserKeyPrefix}new',
      day: _day,
      start: _start,
      end: _end,
      code: '',
      name: '',
      kind: _kind,
    );
    final overlap = _end > _start
        ? findOverlap(
            ref.watch(effectiveClassesProvider) ?? const [],
            candidate,
          )
        : null;
    String time(int minutes) =>
        formatTimeLocalized(context, minutesToTimeOfDay(minutes));

    return GlassScaffold(
      appBar: AppBar(
        title: Text(
          existing == null
              ? t('timetable_add_title')
              : t('timetable_edit_title'),
        ),
        centerTitle: true,
        actions: [
          if (existing != null)
            IconButton(
              tooltip: t('timetable_delete'),
              icon: const Icon(Icons.delete_outline),
              onPressed: () => _once(_remove),
            ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: FilledButton(
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
            ),
            onPressed: () => _once(_save),
            child: Text(t('timetable_save')),
          ),
        ),
      ),
      body: SafeArea(
        bottom: false,
        child: ListView(
          // Dragging the form dismisses the keyboard, as people expect.
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.only(top: 8, bottom: 24),
          children: [
            _padded(
              TextField(
                controller: _name,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                maxLength: kMaxNameLength,
                decoration: InputDecoration(
                  labelText: t('timetable_field_name'),
                  errorText: _nameError ? t('timetable_error_name') : null,
                ),
                onTapOutside: (_) => _unfocus(),
                onChanged: (_) {
                  if (_nameError) setState(() => _nameError = false);
                },
              ),
            ),
            const SizedBox(height: 8),
            _padded(
              TextField(
                controller: _room,
                textInputAction: TextInputAction.done,
                maxLength: kMaxRoomLength,
                decoration: InputDecoration(
                  labelText: t('timetable_field_room'),
                ),
                onTapOutside: (_) => _unfocus(),
                onSubmitted: (_) => _unfocus(),
              ),
            ),
            const SizedBox(height: 8),
            _padded(
              GroupedCard(
                child: Column(
                  children: [
                    SelectorRow(
                      icon: Icons.calendar_today_outlined,
                      color: UniMapAccents.blue,
                      label: t('timetable_field_day'),
                      value: dayName(l10n, _day),
                      onTap: _pickDay,
                    ),
                    const RowDivider(),
                    SelectorRow(
                      icon: kindIcon(_kind),
                      color: UniMapAccents.violet,
                      label: l10n.timetable_field_type,
                      value: kindName(l10n, _kind),
                      onTap: _pickKind,
                    ),
                    const RowDivider(),
                    SelectorRow(
                      icon: Icons.schedule,
                      color: UniMapAccents.teal,
                      label: t('timetable_field_start'),
                      value: time(_start),
                      onTap: () => _pickTime(start: true),
                    ),
                    const RowDivider(),
                    SelectorRow(
                      icon: Icons.schedule,
                      color: UniMapAccents.coral,
                      label: t('timetable_field_end'),
                      value: time(_end),
                      onTap: () => _pickTime(start: false),
                    ),
                  ],
                ),
              ),
            ),
            if (_timeError)
              _padded(
                _Note(
                  text: t('timetable_error_time'),
                  color: theme.colorScheme.error,
                ),
              ),
            if (overlap != null)
              _padded(
                _Note(
                  text: t('timetable_conflict', {
                    'subject': overlap.name,
                    'time': timeRange(context, overlap),
                  }),
                  color: theme.colorScheme.onSurfaceVariant,
                  icon: Icons.warning_amber_rounded,
                ),
              ),
            if (canReset) ...[
              const SizedBox(height: 16),
              _padded(
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton.icon(
                    onPressed: () => _once(_resetToOfficial),
                    icon: const Icon(Icons.restart_alt),
                    label: Text(t('timetable_reset_class')),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

const _sidePadding = EdgeInsets.symmetric(horizontal: 16);

Widget _padded(Widget child) => Padding(padding: _sidePadding, child: child);

class _Note extends StatelessWidget {
  final String text;
  final Color color;
  final IconData? icon;

  const _Note({required this.text, required this.color, this.icon});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      container: true,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(4, 12, 4, 0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (icon != null) ...[
              ExcludeSemantics(child: Icon(icon, size: 18, color: color)),
              const SizedBox(width: 8),
            ],
            Expanded(
              child: Text(
                text,
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(color: color),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
