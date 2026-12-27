import 'package:the_blue_pocket/features/timetable/data/timetable_models.dart';

/// Version of the saved JSON. Bump it, and migrate, if the shape ever changes.
const int kOverridesVersion = 1;

/// Keys of classes the person added start with this; official keys never do.
const String kUserKeyPrefix = '+';

bool isUserKey(String key) => key.startsWith(kUserKeyPrefix);

String selectionId(TimetableSelection s) =>
    '${s.semesterId}|${s.programme}|${s.groupId}';

/// What choosing a new timetable means for the changes already saved.
class SwitchImpact {
  /// Edits and removals of the current group, which a different group deletes.
  final int groupBound;

  /// Classes the person added. They carry no dates, so they stay by default.
  final int added;

  /// The new choice differs from the one the saved changes belong to.
  final bool switching;

  const SwitchImpact({
    required this.groupBound,
    required this.added,
    required this.switching,
  });

  /// Added classes would silently carry over, so the person is asked.
  bool get offersKeepAdded => switching && added > 0;

  bool get needsConfirm => groupBound > 0 || offersKeepAdded;
}

/// Compares [next] with the choice the saved [overrides] belong to.
SwitchImpact switchImpact({
  required TimetableSelection next,
  required TimetableOverrides overrides,
}) {
  final switching = overrides.selectionId != selectionId(next);
  return SwitchImpact(
    groupBound: switching ? overrides.groupBoundCount : 0,
    added: overrides.added.length,
    switching: switching,
  );
}

/// The fields of an official class the person changed. Only changed fields
/// are kept, so an unedited field still follows later official updates.
class ClassPatch {
  final String? name;

  /// An empty string means the room was cleared.
  final String? room;
  final int? day;
  final int? start;
  final int? end;
  final ClassKind? kind;

  /// What the official class had, in each field this patch changes, when the
  /// person saved it. Later official updates are compared against this to spot
  /// a change the person's edit is now hiding. Empty for edits saved before
  /// this was recorded, which are never reported.
  final Map<String, Object> base;

  const ClassPatch({
    this.name,
    this.room,
    this.day,
    this.start,
    this.end,
    this.kind,
    this.base = const {},
  });

  static Object _officialField(ClassEntry c, String field) => switch (field) {
    'name' => c.name,
    'room' => c.room ?? '',
    'day' => c.day,
    'start' => c.start,
    'end' => c.end,
    'kind' => c.kind.name,
    _ => '',
  };

  /// Null when [edited] matches [official].
  static ClassPatch? diff(ClassEntry official, ClassEntry edited) {
    final patch = ClassPatch(
      name: edited.name == official.name ? null : edited.name,
      room: edited.room == official.room ? null : edited.room ?? '',
      day: edited.day == official.day ? null : edited.day,
      start: edited.start == official.start ? null : edited.start,
      end: edited.end == official.end ? null : edited.end,
      kind: edited.kind == official.kind ? null : edited.kind,
    );
    return patch.toJson().isEmpty ? null : patch.withBase(official);
  }

  /// This patch, remembering [official] as what it was made against.
  ClassPatch withBase(ClassEntry official) => ClassPatch(
    name: name,
    room: room,
    day: day,
    start: start,
    end: end,
    kind: kind,
    base: {for (final f in toJson().keys) f: _officialField(official, f)},
  );

  /// True when [official] now differs, in a field this patch overrides, from
  /// both what it was when the patch was made and what this patch sets.
  bool isStale(ClassEntry official) {
    if (base.isEmpty) return false;
    final applied = apply(official);
    return base.entries.any(
      (e) =>
          _officialField(official, e.key) != e.value &&
          _officialField(official, e.key) != _officialField(applied, e.key),
    );
  }

  ClassEntry apply(ClassEntry c) => c.withDetails(
    name: name ?? c.name,
    room: room == null ? c.room : (room!.isEmpty ? null : room),
    day: day ?? c.day,
    start: start ?? c.start,
    end: end ?? c.end,
    kind: kind ?? c.kind,
  );

  Map<String, dynamic> toJson() => {
    'name': ?name,
    'room': ?room,
    'day': ?day,
    'start': ?start,
    'end': ?end,
    'kind': ?kind?.name,
  };

  /// [toJson] plus [base], for saving.
  Map<String, dynamic> toStoredJson() => {
    ...toJson(),
    if (base.isNotEmpty) 'base': base,
  };

  factory ClassPatch.fromJson(Map<String, dynamic> json) => ClassPatch(
    name: json['name'] as String?,
    room: json['room'] as String?,
    day: json['day'] as int?,
    start: json['start'] as int?,
    end: json['end'] as int?,
    kind: json['kind'] == null ? null : ClassKind.parse(json['kind'] as String),
    base: {
      for (final e
          in (json['base'] as Map<String, dynamic>? ?? const {}).entries)
        e.key: e.value as Object,
    },
  );
}

/// What a person changed in one group's official timetable.
class TimetableOverrides {
  /// The [selectionId] these changes belong to.
  final String selectionId;

  /// By official class key.
  final Map<String, ClassPatch> edits;

  /// Official classes the person removed, by key.
  final Set<String> hidden;
  final List<ClassEntry> added;

  const TimetableOverrides({
    required this.selectionId,
    this.edits = const {},
    this.hidden = const {},
    this.added = const [],
  });

  bool get isEmpty => edits.isEmpty && hidden.isEmpty && added.isEmpty;

  /// Edits and removed classes: they describe one group's official classes, so
  /// choosing another group deletes them. Added classes are the person's own
  /// and stay.
  int get groupBoundCount => edits.length + hidden.length;

  /// These changes as they apply to the group [id]: its edits and removals if
  /// they are the saved ones, otherwise none; added classes always.
  TimetableOverrides forSelection(String id) => selectionId == id
      ? this
      : TimetableOverrides(selectionId: id, added: added);

  TimetableOverrides copyWith({
    Map<String, ClassPatch>? edits,
    Set<String>? hidden,
    List<ClassEntry>? added,
  }) => TimetableOverrides(
    selectionId: selectionId,
    edits: edits ?? this.edits,
    hidden: hidden ?? this.hidden,
    added: added ?? this.added,
  );

  Map<String, dynamic> toJson() => {
    'v': kOverridesVersion,
    'selection': selectionId,
    'edits': {for (final e in edits.entries) e.key: e.value.toStoredJson()},
    'hidden': hidden.toList(),
    'added': [for (final c in added) c.toJson()],
  };

  factory TimetableOverrides.fromJson(Map<String, dynamic> json) {
    if ((json['v'] ?? kOverridesVersion) != kOverridesVersion) {
      throw FormatException('Unsupported timetable edits version ${json['v']}');
    }
    return TimetableOverrides(
      selectionId: json['selection'] as String,
      edits: {
        for (final e in (json['edits'] as Map<String, dynamic>).entries)
          e.key: ClassPatch.fromJson(e.value as Map<String, dynamic>),
      },
      hidden: {for (final k in json['hidden'] as List) k as String},
      added: [
        for (final c in json['added'] as List)
          ClassEntry.fromJson(c as Map<String, dynamic>),
      ],
    );
  }
}

/// The official classes with [overrides] applied, then the added ones.
/// Edits and removals for classes the official data no longer has are ignored
/// but stay stored, in case a later update brings the class back.
List<ClassEntry> applyOverrides(
  List<ClassEntry> official,
  TimetableOverrides overrides,
) => [
  for (final c in official)
    if (!overrides.hidden.contains(c.key))
      overrides.edits[c.key]?.apply(c) ?? c,
  ...overrides.added,
];

/// Edits and removals for classes the official timetable no longer has, which
/// can happen after an update. They stay saved but have nothing to apply to.
class OrphanedChanges {
  final Set<String> edits;
  final Set<String> hidden;

  const OrphanedChanges({this.edits = const {}, this.hidden = const {}});

  int get count => edits.length + hidden.length;

  bool get isEmpty => count == 0;
}

OrphanedChanges findOrphans(
  List<ClassEntry> official,
  TimetableOverrides overrides,
) {
  final keys = {for (final c in official) c.key};
  return OrphanedChanges(
    edits: {
      for (final k in overrides.edits.keys)
        if (!keys.contains(k)) k,
    },
    hidden: {
      for (final k in overrides.hidden)
        if (!keys.contains(k)) k,
    },
  );
}

/// [overrides] without the changes [findOrphans] reports. Classes the person
/// added are never orphaned.
TimetableOverrides withoutOrphans(
  List<ClassEntry> official,
  TimetableOverrides overrides,
) {
  final keys = {for (final c in official) c.key};
  return overrides.copyWith(
    edits: {
      for (final e in overrides.edits.entries)
        if (keys.contains(e.key)) e.key: e.value,
    },
    hidden: {
      for (final k in overrides.hidden)
        if (keys.contains(k)) k,
    },
  );
}

/// Keys of edited classes whose official version has changed, in a field the
/// person overrode, since they saved the edit. Their own version is still the
/// one shown.
Set<String> findDrifted(
  List<ClassEntry> official,
  TimetableOverrides overrides,
) {
  final byKey = {for (final c in official) c.key: c};
  final drifted = <String>{};
  for (final e in overrides.edits.entries) {
    final c = byKey[e.key];
    if (c != null && e.value.isStale(c)) drifted.add(e.key);
  }
  return drifted;
}

/// A class in [classes] that overlaps [candidate], other than [candidate]
/// itself.
ClassEntry? findOverlap(List<ClassEntry> classes, ClassEntry candidate) {
  for (final c in classes) {
    if (c.key != candidate.key &&
        c.day == candidate.day &&
        c.start < candidate.end &&
        candidate.start < c.end) {
      return c;
    }
  }
  return null;
}

/// A field of a class that a person can change.
enum ClassField { name, room, day, time, kind }

/// The fields in which [mine] differs from [official].
List<ClassField> changedFields(ClassEntry official, ClassEntry mine) => [
  if (official.name != mine.name) ClassField.name,
  if ((official.room ?? '') != (mine.room ?? '')) ClassField.room,
  if (official.day != mine.day) ClassField.day,
  if (official.start != mine.start || official.end != mine.end) ClassField.time,
  if (official.kind != mine.kind) ClassField.kind,
];

/// An official class next to the person's edited version of it.
class EditedClass {
  final ClassEntry official;
  final ClassEntry mine;
  final List<ClassField> fields;

  /// The official class changed, in a field the person edited, after they
  /// saved the edit.
  final bool officialChanged;

  const EditedClass({
    required this.official,
    required this.mine,
    required this.fields,
    required this.officialChanged,
  });
}

/// Everything a person changed, for reviewing it against the official
/// timetable. Each list is in week order.
class ChangeSummary {
  final List<EditedClass> edited;

  /// Official classes the person removed.
  final List<ClassEntry> removed;
  final List<ClassEntry> added;

  const ChangeSummary({
    this.edited = const [],
    this.removed = const [],
    this.added = const [],
  });

  int get count => edited.length + removed.length + added.length;

  bool get isEmpty => count == 0;
}

int _weekOrder(ClassEntry a, ClassEntry b) =>
    a.day != b.day ? a.day.compareTo(b.day) : a.start.compareTo(b.start);

/// What [overrides] changes in [official]. Changes to classes the official
/// timetable no longer has are left out, as in [applyOverrides]; an edit that
/// no longer differs from the official class is not a change.
ChangeSummary summarizeChanges(
  List<ClassEntry> official,
  TimetableOverrides overrides,
) {
  final drifted = findDrifted(official, overrides);
  final edited = <EditedClass>[];
  final removed = <ClassEntry>[];
  for (final c in official) {
    if (overrides.hidden.contains(c.key)) {
      removed.add(c);
      continue;
    }
    final patch = overrides.edits[c.key];
    if (patch == null) continue;
    final mine = patch.apply(c);
    final fields = changedFields(c, mine);
    if (fields.isEmpty) continue;
    edited.add(
      EditedClass(
        official: c,
        mine: mine,
        fields: fields,
        officialChanged: drifted.contains(c.key),
      ),
    );
  }
  return ChangeSummary(
    edited: edited..sort((a, b) => _weekOrder(a.mine, b.mine)),
    removed: removed..sort(_weekOrder),
    added: [...overrides.added]..sort(_weekOrder),
  );
}
