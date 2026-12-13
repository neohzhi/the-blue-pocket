import 'package:the_blue_pocket/features/timetable/data/timetable_models.dart';

/// Version of the saved JSON. Bump it, and migrate, if the shape ever changes.
const int kOverridesVersion = 1;

/// Keys of classes the person added start with this; official keys never do.
const String kUserKeyPrefix = '+';

bool isUserKey(String key) => key.startsWith(kUserKeyPrefix);

String selectionId(TimetableSelection s) =>
    '${s.semesterId}|${s.programme}|${s.groupId}';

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
    base: {
      for (final f in toJson().keys) f: _officialField(official, f),
    },
  );

  /// True when [official] now differs, in a field this patch overrides, from
  /// what it was when the patch was made.
  bool isStale(ClassEntry official) =>
      base.entries.any((e) => _officialField(official, e.key) != e.value);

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
