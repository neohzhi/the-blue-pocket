import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:the_blue_pocket/core/widgets/app_snack_bar.dart';
import 'package:the_blue_pocket/core/widgets/glass/glass_scaffold.dart';
import 'package:the_blue_pocket/features/settings/widgets/settings_section.dart';
import 'package:the_blue_pocket/features/timetable/data/timetable_models.dart';
import 'package:the_blue_pocket/features/timetable/providers/timetable_overrides_provider.dart';
import 'package:the_blue_pocket/features/timetable/providers/timetable_providers.dart';
import 'package:the_blue_pocket/features/timetable/timetable_overrides.dart';
import 'package:the_blue_pocket/features/timetable/widgets/timetable_labels.dart';
import 'package:the_blue_pocket/features/transit/data/route_models.dart';
import 'package:the_blue_pocket/l10n/locale_provider.dart';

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

  @override
  void dispose() {
    _name.dispose();
    _room.dispose();
    super.dispose();
  }

  String? get _roomOrNull {
    final room = _room.text.trim();
    return room.isEmpty ? null : room;
  }

  Future<void> _pickTime({required bool start}) async {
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
        // Moving the start keeps the class as long as it was.
        if (length > 0) _end = (minutes + length).clamp(0, 24 * 60 - 1);
      } else {
        _end = minutes;
      }
      _timeError = false;
    });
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
    final existing = widget.entry!;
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
    await ref
        .read(timetableOverridesProvider.notifier)
        .resetClass(widget.entry!.key);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final t = ref.watch(translationProvider);
    final theme = Theme.of(context);
    final existing = widget.entry;
    final canReset =
        existing != null &&
        ref.watch(timetableOverridesProvider).edits.containsKey(existing.key);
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
              onPressed: _remove,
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
            onPressed: _save,
            child: Text(t('timetable_save')),
          ),
        ),
      ),
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            TextField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              maxLength: 80,
              decoration: InputDecoration(
                labelText: t('timetable_field_name'),
                errorText: _nameError ? t('timetable_error_name') : null,
              ),
              onChanged: (_) {
                if (_nameError) setState(() => _nameError = false);
              },
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _room,
              textInputAction: TextInputAction.done,
              maxLength: 40,
              decoration: InputDecoration(labelText: t('timetable_field_room')),
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<int>(
              initialValue: _day,
              decoration: InputDecoration(labelText: t('timetable_field_day')),
              items: [
                for (var d = 1; d <= 7; d++)
                  DropdownMenuItem(value: d, child: Text(dayName(t, d))),
              ],
              onChanged: (d) => setState(() => _day = d ?? _day),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<ClassKind>(
              initialValue: _kind,
              decoration: InputDecoration(labelText: t('timetable_field_type')),
              items: [
                for (final k in ClassKind.values)
                  DropdownMenuItem(
                    value: k,
                    child: Text(kindLabel(t, k) ?? t('timetable_kind_other')),
                  ),
              ],
              onChanged: (k) => setState(() => _kind = k ?? _kind),
            ),
            const SizedBox(height: 16),
            GroupedCard(
              child: Column(
                children: [
                  ListTile(
                    title: Text(t('timetable_field_start')),
                    trailing: Text(
                      time(_start),
                      style: theme.textTheme.titleMedium,
                    ),
                    onTap: () => _pickTime(start: true),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    title: Text(t('timetable_field_end')),
                    trailing: Text(
                      time(_end),
                      style: theme.textTheme.titleMedium,
                    ),
                    onTap: () => _pickTime(start: false),
                  ),
                ],
              ),
            ),
            if (_timeError)
              _Note(
                text: t('timetable_error_time'),
                color: theme.colorScheme.error,
              ),
            if (overlap != null)
              _Note(
                text: t('timetable_conflict', {
                  'subject': overlap.name,
                  'time': timeRange(context, overlap),
                }),
                color: theme.colorScheme.onSurfaceVariant,
                icon: Icons.warning_amber_rounded,
              ),
            if (canReset) ...[
              const SizedBox(height: 16),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  onPressed: _resetToOfficial,
                  icon: const Icon(Icons.restart_alt),
                  label: Text(t('timetable_reset_class')),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Note extends StatelessWidget {
  final String text;
  final Color color;
  final IconData? icon;

  const _Note({required this.text, required this.color, this.icon});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(4, 12, 4, 0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 18, color: color),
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
