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

  /// The saved changes for the chosen group; see [TimetableOverrides.forSelection].
  TimetableOverrides get _current => state.forSelection(_currentId);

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
  /// changed, rebases them against [official], and prunes patches that now
  /// match the official timetable (avoiding permanent no-op ghost overrides).
  Future<void> keepDrifted(List<ClassEntry> official) {
    final byKey = {for (final c in official) c.key: c};
    final nextEdits = <String, ClassPatch>{};
    for (final e in _current.edits.entries) {
      final officialClass = byKey[e.key];
      if (officialClass == null) {
        nextEdits[e.key] = e.value;
        continue;
      }
      final applied = e.value.apply(officialClass);
      final rebased = ClassPatch.diff(officialClass, applied);
      if (e.value.isStale(officialClass) || rebased == null) {
        if (rebased != null) nextEdits[e.key] = rebased;
      } else {
        nextEdits[e.key] = e.value;
      }
    }
    return _set(_current.copyWith(edits: nextEdits));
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

  /// Makes [selection] the chosen group with [changes] as its only changes,
  /// dropping everything saved before (an import). Both are set in the same
  /// turn, before either is written, so nothing waits on the disk between them
  /// and the old changes cannot come back for this group. If the app stops
  /// between the two writes, the next start finds changes for a group other
  /// than the chosen one, which [forSelection] ignores apart from added classes.
  Future<void> replaceTimetable(
    TimetableSelection selection,
    TimetableOverrides changes,
  ) {
    assert(changes.selectionId == selectionId(selection));
    final overrides = _set(changes);
    final chosen = ref
        .read(timetableSelectionProvider.notifier)
        .select(selection);
    return Future.wait([overrides, chosen]);
  }

  /// Forgets the edits and removals saved for any group other than [next],
  /// and keeps the classes the person added unless [keepAdded] is false. Call
  /// it before selecting [next], so no stale changes can reappear if the old
  /// group is ever chosen again.
  Future<void> discardForSelection(
    TimetableSelection next, {
    bool keepAdded = true,
  }) async {
    final id = selectionId(next);
    if (state.selectionId == id) return;
    await _set(
      keepAdded ? state.forSelection(id) : TimetableOverrides(selectionId: id),
    );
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
  final overrides = ref
      .watch(timetableOverridesProvider)
      .forSelection(selectionId(selection));
  return applyOverrides(group.classes, overrides);
});

/// Saved changes that no longer match the official timetable, for the chosen
/// group.
final orphanedChangesProvider = Provider<OrphanedChanges>((ref) {
  final selection = ref.watch(timetableSelectionProvider);
  final group = ref.watch(selectedGroupProvider).value;
  if (selection == null || group == null) return const OrphanedChanges();
  final overrides = ref
      .watch(timetableOverridesProvider)
      .forSelection(selectionId(selection));
  return findOrphans(group.classes, overrides);
});

/// Keys of edited classes whose official version has changed since the edit,
/// for the chosen group.
final driftedChangesProvider = Provider<Set<String>>((ref) {
  final selection = ref.watch(timetableSelectionProvider);
  final group = ref.watch(selectedGroupProvider).value;
  if (selection == null || group == null) return const {};
  final overrides = ref
      .watch(timetableOverridesProvider)
      .forSelection(selectionId(selection));
  return findDrifted(group.classes, overrides);
});

/// What the person changed in the chosen group, for the review screen.
final changeSummaryProvider = Provider<ChangeSummary>((ref) {
  final selection = ref.watch(timetableSelectionProvider);
  final group = ref.watch(selectedGroupProvider).value;
  if (selection == null || group == null) return const ChangeSummary();
  final overrides = ref
      .watch(timetableOverridesProvider)
      .forSelection(selectionId(selection));
  return summarizeChanges(group.classes, overrides);
});
