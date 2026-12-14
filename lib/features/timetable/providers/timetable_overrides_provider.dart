import 'dart:convert';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:the_blue_pocket/core/storage/safe_prefs.dart';
import 'package:the_blue_pocket/features/timetable/data/timetable_models.dart';
import 'package:the_blue_pocket/features/timetable/providers/timetable_providers.dart';
import 'package:the_blue_pocket/features/timetable/timetable_overrides.dart';

class TimetableOverridesNotifier extends Notifier<TimetableOverrides> {
  static const _key = 'timetable_edits';

  @override
  TimetableOverrides build() => const TimetableOverrides(selectionId: '');

  /// Called before runApp. Unreadable data is dropped rather than crashing.
  Future<void> load() => withPrefs('timetable edits', (prefs) async {
    final raw = prefs.getString(_key);
    if (raw == null) return;
    try {
      state = TimetableOverrides.fromJson(
        jsonDecode(raw) as Map<String, dynamic>,
      );
    } catch (e) {
      debugPrint('Ignoring unreadable timetable edits: $e');
    }
  });

  String get _currentId {
    final selection = ref.read(timetableSelectionProvider);
    return selection == null ? '' : selectionId(selection);
  }

  /// The saved changes if they belong to the chosen group, else a clean slate.
  TimetableOverrides get _current => state.selectionId == _currentId
      ? state
      : TimetableOverrides(selectionId: _currentId);

  Future<void> _set(TimetableOverrides next) async {
    state = next;
    await withPrefs(
      'timetable edits',
      (prefs) => next.isEmpty
          ? prefs.remove(_key)
          : prefs.setString(_key, jsonEncode(next.toJson())),
    );
  }

  Future<void> saveEdit(ClassEntry official, ClassEntry edited) {
    final patch = ClassPatch.diff(official, edited);
    final edits = {..._current.edits}..remove(official.key);
    if (patch != null) edits[official.key] = patch;
    return _set(_current.copyWith(edits: edits));
  }

  /// Adds [entry], or replaces the added class with the same key.
  Future<void> saveAdded(ClassEntry entry) {
    final added = [
      for (final c in _current.added)
        if (c.key != entry.key) c,
      entry,
    ];
    return _set(_current.copyWith(added: added));
  }

  Future<void> removeAdded(String key) => _set(
    _current.copyWith(
      added: [
        for (final c in _current.added)
          if (c.key != key) c,
      ],
    ),
  );

  Future<void> hide(String key) =>
      _set(_current.copyWith(hidden: {..._current.hidden, key}));

  Future<void> restore(String key) =>
      _set(_current.copyWith(hidden: {..._current.hidden}..remove(key)));

  Future<void> resetClass(String key) =>
      _set(_current.copyWith(edits: {..._current.edits}..remove(key)));

  /// Back to the official timetable.
  Future<void> clear() => _set(TimetableOverrides(selectionId: _currentId));

  /// Drops the changes that no longer match anything in [official].
  Future<void> discardOrphans(List<ClassEntry> official) =>
      _set(withoutOrphans(official, _current));

  /// Keeps the person's version of the edited classes whose official version
  /// changed, and stops reporting those changes.
  Future<void> keepDrifted(List<ClassEntry> official) {
    final byKey = {for (final c in official) c.key: c};
    return _set(
      _current.copyWith(
        edits: {
          for (final e in _current.edits.entries)
            e.key: byKey[e.key] != null && e.value.isStale(byKey[e.key]!)
                ? e.value.withBase(byKey[e.key]!)
                : e.value,
        },
      ),
    );
  }

  /// Drops the edits to classes whose official version changed, so the new
  /// official version shows.
  Future<void> useOfficialForDrifted(List<ClassEntry> official) {
    final drifted = findDrifted(official, _current);
    return _set(
      _current.copyWith(
        edits: {
          for (final e in _current.edits.entries)
            if (!drifted.contains(e.key)) e.key: e.value,
        },
      ),
    );
  }

  /// Forgets changes saved for any group other than [next]. Call it before
  /// selecting [next], so no stale changes can reappear if the old group is
  /// ever chosen again.
  Future<void> discardForSelection(TimetableSelection next) async {
    final id = selectionId(next);
    if (state.selectionId != id) {
      await _set(TimetableOverrides(selectionId: id));
    }
  }
}

final timetableOverridesProvider =
    NotifierProvider<TimetableOverridesNotifier, TimetableOverrides>(
      TimetableOverridesNotifier.new,
    );

/// The chosen group's classes with the person's changes applied; null when
/// nothing is chosen or the group's data is not available.
final effectiveClassesProvider = Provider<List<ClassEntry>?>((ref) {
  final selection = ref.watch(timetableSelectionProvider);
  final group = ref.watch(selectedGroupProvider).value;
  if (selection == null || group == null) return null;
  final overrides = ref.watch(timetableOverridesProvider);
  return overrides.selectionId == selectionId(selection)
      ? applyOverrides(group.classes, overrides)
      : group.classes;
});

/// Saved changes that no longer match the official timetable, for the chosen
/// group.
final orphanedChangesProvider = Provider<OrphanedChanges>((ref) {
  final selection = ref.watch(timetableSelectionProvider);
  final group = ref.watch(selectedGroupProvider).value;
  final overrides = ref.watch(timetableOverridesProvider);
  if (selection == null ||
      group == null ||
      overrides.selectionId != selectionId(selection)) {
    return const OrphanedChanges();
  }
  return findOrphans(group.classes, overrides);
});

/// Keys of edited classes whose official version has changed since the edit,
/// for the chosen group.
final driftedChangesProvider = Provider<Set<String>>((ref) {
  final selection = ref.watch(timetableSelectionProvider);
  final group = ref.watch(selectedGroupProvider).value;
  final overrides = ref.watch(timetableOverridesProvider);
  if (selection == null ||
      group == null ||
      overrides.selectionId != selectionId(selection)) {
    return const {};
  }
  return findDrifted(group.classes, overrides);
});

/// What the person changed in the chosen group, for the review screen.
final changeSummaryProvider = Provider<ChangeSummary>((ref) {
  final selection = ref.watch(timetableSelectionProvider);
  final group = ref.watch(selectedGroupProvider).value;
  final overrides = ref.watch(timetableOverridesProvider);
  if (selection == null ||
      group == null ||
      overrides.selectionId != selectionId(selection)) {
    return const ChangeSummary();
  }
  return summarizeChanges(group.classes, overrides);
});
