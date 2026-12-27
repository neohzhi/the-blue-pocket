import 'dart:convert';

import 'package:the_blue_pocket/features/timetable/data/timetable_models.dart';
import 'package:the_blue_pocket/features/timetable/timetable_overrides.dart';

/// Marks a file as one of ours, and which kind.
const String kShareApp = 'the_blue_pocket';
const String kShareKind = 'timetable';

/// Version of the shared file. Bump it only for a change older apps cannot
/// read; they then refuse the file instead of misreading it.
const int kShareVersion = 1;

/// A real timetable is a few KB. Anything near this is not one.
const int kShareMaxBytes = 256 * 1024;

/// Longest room name accepted in edits and shared files. Bundled official
/// rooms reach 98 characters.
const int kMaxRoomLength = 120;

/// Longest class name accepted in edits and shared files.
const int kMaxNameLength = 120;

const int _maxEdits = 500;
const int _maxHidden = 500;
const int _maxAdded = 200;
const int _maxKey = 100;
const int _maxName = kMaxNameLength;
const int _maxTag = 120;
const int _maxShort = 60;

enum TimetableShareProblem {
  /// Not JSON, or not one of ours.
  notATimetable,

  /// Made by a newer version of the app than this one.
  newerVersion,

  tooLarge,

  /// One of ours, but the content is malformed or out of range.
  invalid,
}

class TimetableShareException implements Exception {
  final TimetableShareProblem problem;

  const TimetableShareException(this.problem);

  @override
  String toString() => 'TimetableShareException($problem)';
}

/// What another student's file holds: which official group they use, and the
/// changes they made to it.
class SharedTimetable {
  final TimetableSelection selection;
  final TimetableOverrides changes;

  const SharedTimetable({required this.selection, required this.changes});
}

/// The file text for [selection] and the person's [changes], which are cut
/// down to the added classes if they belong to another group. Holds only the
/// timetable: nothing about the person.
String encodeSharedTimetable(
  TimetableSelection selection,
  TimetableOverrides changes,
) {
  final id = selectionId(selection);
  return jsonEncode({
    'app': kShareApp,
    'kind': kShareKind,
    'v': kShareVersion,
    'selection': {
      'semesterId': selection.semesterId,
      'programme': selection.programme,
      'groupId': selection.groupId,
    },
    'changes': changes.forSelection(id).toJson(),
  });
}

/// Reads and checks a file from another student. Throws
/// [TimetableShareException]; never anything else, whatever the input.
SharedTimetable decodeSharedTimetable(String text) {
  if (text.length > kShareMaxBytes) {
    throw const TimetableShareException(TimetableShareProblem.tooLarge);
  }
  final Object? root;
  try {
    // Some apps put a byte order mark in front of a text file.
    root = jsonDecode(text.startsWith('\uFEFF') ? text.substring(1) : text);
  } catch (_) {
    throw const TimetableShareException(TimetableShareProblem.notATimetable);
  }
  if (root is! Map || root['app'] != kShareApp || root['kind'] != kShareKind) {
    throw const TimetableShareException(TimetableShareProblem.notATimetable);
  }
  final version = root['v'];
  if (version is! int || version < 1) _invalid();
  if (version > kShareVersion) {
    throw const TimetableShareException(TimetableShareProblem.newerVersion);
  }
  try {
    return _decode(root);
  } on TimetableShareException {
    rethrow;
  } catch (_) {
    // A wrong type anywhere in the file surfaces as a cast error.
    _invalid();
  }
}

Never _invalid() =>
    throw const TimetableShareException(TimetableShareProblem.invalid);

SharedTimetable _decode(Map<dynamic, dynamic> root) {
  final raw = root['selection'] as Map;
  final selection = (
    semesterId: raw['semesterId'] as String,
    programme: raw['programme'] as String,
    groupId: raw['groupId'] as String,
  );
  for (final part in [
    selection.semesterId,
    selection.programme,
    selection.groupId,
  ]) {
    // `|` joins the parts of the selection id, so it cannot be inside one.
    if (part.isEmpty || part.length > _maxKey || part.contains('|')) _invalid();
  }

  final json = Map<String, dynamic>.from(root['changes'] as Map);
  final inner = json['v'] ?? kOverridesVersion;
  if (inner is! int || inner < 1) _invalid();
  if (inner > kOverridesVersion) {
    throw const TimetableShareException(TimetableShareProblem.newerVersion);
  }
  final rawChanges = TimetableOverrides.fromJson(json);
  if (rawChanges.selectionId != selectionId(selection)) _invalid();
  final changes = TimetableOverrides(
    selectionId: rawChanges.selectionId,
    edits: {
      for (final e in rawChanges.edits.entries)
        // Preserve '' sentinel on ClassPatch.room ("room cleared"); trim whitespace.
        e.key: e.value.room == null
            ? e.value
            : ClassPatch(
                name: e.value.name,
                room: e.value.room!.trim(),
                day: e.value.day,
                start: e.value.start,
                end: e.value.end,
                kind: e.value.kind,
                base: e.value.base,
              ),
    },
    hidden: rawChanges.hidden,
    added: [
      for (final a in rawChanges.added)
        a.withDetails(
          name: a.name,
          room: _trimmedOrNull(a.room),
          day: a.day,
          start: a.start,
          end: a.end,
          kind: a.kind,
        ),
    ],
  );
  _checkChanges(changes);
  return SharedTimetable(selection: selection, changes: changes);
}

String? _trimmedOrNull(String? value) {
  final trimmed = value?.trim();
  return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
}

void _checkChanges(TimetableOverrides c) {
  if (c.edits.length > _maxEdits ||
      c.hidden.length > _maxHidden ||
      c.added.length > _maxAdded) {
    _invalid();
  }
  for (final key in [...c.edits.keys, ...c.hidden]) {
    // Official keys never start with the added-class prefix.
    if (key.isEmpty || key.length > _maxKey || isUserKey(key)) _invalid();
  }
  for (final patch in c.edits.values) {
    _checkPatch(patch);
  }
  final keys = <String>{};
  for (final a in c.added) {
    if (!isUserKey(a.key) || a.key.length > _maxKey || !keys.add(a.key)) {
      _invalid();
    }
    if (!isSaneClass(a) ||
        a.code.length > _maxShort ||
        (a.tag?.length ?? 0) > _maxTag ||
        (a.room?.length ?? 0) > kMaxRoomLength) {
      _invalid();
    }
  }
}

void _checkPatch(ClassPatch p) {
  final name = p.name;
  if (name != null && (name.trim().isEmpty || name.length > _maxName)) {
    _invalid();
  }
  if ((p.room?.length ?? 0) > kMaxRoomLength) _invalid();
  final day = p.day;
  if (day != null && (day < 1 || day > 7)) _invalid();
  final start = p.start;
  if (start != null && (start < 0 || start > 1439)) _invalid();
  final end = p.end;
  if (end != null && (end < 1 || end > 1440)) _invalid();
  if (start != null && end != null && start >= end) _invalid();
  const fields = {'name', 'room', 'day', 'start', 'end', 'kind'};
  for (final e in p.base.entries) {
    final v = e.value;
    if (!fields.contains(e.key) ||
        !(v is int || (v is String && v.length <= _maxName))) {
      _invalid();
    }
  }
}

/// A class the app can show: a real weekday, and a time range inside one day.
bool isSaneClass(ClassEntry c) =>
    c.day >= 1 &&
    c.day <= 7 &&
    c.start >= 0 &&
    c.start < c.end &&
    c.end <= 1440 &&
    c.name.trim().isNotEmpty &&
    c.name.length <= _maxName;

/// Whether [changes] leave [official] with only classes the app can show,
/// including hidden classes that have edits (so restoring them later cannot
/// produce an invalid time range).
bool changesApplySanely(List<ClassEntry> official, TimetableOverrides changes) {
  if (!applyOverrides(official, changes).every(isSaneClass)) return false;
  for (final c in official) {
    final patch = changes.edits[c.key];
    if (patch != null && !isSaneClass(patch.apply(c))) return false;
  }
  return true;
}
