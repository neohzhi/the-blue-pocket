import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:the_blue_pocket/core/storage/safe_prefs.dart';
import 'package:the_blue_pocket/features/timetable/data/timetable_catalogue.dart';
import 'package:the_blue_pocket/features/timetable/data/timetable_models.dart';

final timetableIndexProvider = FutureProvider<TimetableIndex>(
  (ref) => loadTimetableIndex(),
);

/// The groups of one programme file from the index.
final programmeGroupsProvider = FutureProvider.autoDispose
    .family<List<GroupTimetable>, String>(
      (ref, file) => loadProgrammeGroups(file),
    );

class TimetableSelectionNotifier extends Notifier<TimetableSelection?> {
  static const _semesterKey = 'timetable_semester';
  static const _programmeKey = 'timetable_programme';
  static const _groupKey = 'timetable_group';

  @override
  TimetableSelection? build() => null;

  /// Called before runApp.
  Future<void> load() => withPrefs('timetable selection', (prefs) async {
    final semester = prefs.getString(_semesterKey);
    final programme = prefs.getString(_programmeKey);
    final group = prefs.getString(_groupKey);
    if (semester == null || programme == null || group == null) return;
    state = (semesterId: semester, programme: programme, groupId: group);
  });

  Future<void> select(TimetableSelection selection) async {
    state = selection;
    await withPrefs('timetable selection', (prefs) async {
      await prefs.setString(_semesterKey, selection.semesterId);
      await prefs.setString(_programmeKey, selection.programme);
      await prefs.setString(_groupKey, selection.groupId);
    });
  }
}

final timetableSelectionProvider =
    NotifierProvider<TimetableSelectionNotifier, TimetableSelection?>(
      TimetableSelectionNotifier.new,
    );

/// The chosen group's timetable. Null when nothing is chosen, or when the
/// bundled timetable no longer contains the saved group (a new semester). A
/// blank timetable has no official classes and needs no bundled data.
final selectedGroupProvider = FutureProvider<GroupTimetable?>((ref) async {
  final selection = ref.watch(timetableSelectionProvider);
  if (selection == null) return null;
  if (isBlankSelection(selection)) return kBlankGroup;
  final index = await ref.watch(timetableIndexProvider.future);
  final programme = index
      .semester(selection.semesterId)
      ?.programme(selection.programme);
  if (programme == null) return null;
  final groups = await ref.watch(
    programmeGroupsProvider(programme.file).future,
  );
  return groups.where((g) => g.id == selection.groupId).firstOrNull;
});
