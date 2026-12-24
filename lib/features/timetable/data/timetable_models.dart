/// JSON written by `tool/timetable/convert_fet.py` and bundled in
/// `assets/timetable/`. Unknown fields are ignored so the format can grow.
library;

/// Schema this build reads. Raised only for a breaking change to the JSON.
const int kTimetableSchema = 1;

enum ClassKind {
  lecture,
  lab,
  tutorial,
  online,
  other;

  /// An icon hint only: the source's own `tag` is what the person sees.
  static ClassKind parse(String? name) =>
      values.firstWhere((k) => k.name == name, orElse: () => other);
}

void _checkSchema(Map<String, dynamic> json) {
  if (json['schema'] != kTimetableSchema) {
    throw FormatException('Unsupported timetable schema ${json['schema']}');
  }
}

class ClassEntry {
  /// Identity inside a group: `subject|weekday|startMinute`.
  final String key;

  /// 1 = Monday .. 7 = Sunday, as in [DateTime.weekday].
  final int day;

  /// Minutes since midnight, campus time.
  final int start;
  final int end;

  /// Empty for the few subjects the source lists without a code.
  final String code;
  final String name;
  final ClassKind kind;
  final String? tag;
  final String? room;

  const ClassEntry({
    required this.key,
    required this.day,
    required this.start,
    required this.end,
    required this.code,
    required this.name,
    required this.kind,
    this.tag,
    this.room,
  });

  /// The same class with the details a person can edit replaced. `key`, `code`
  /// and `tag` stay, so an edited class keeps its identity.
  ClassEntry withDetails({
    required String name,
    required String? room,
    required int day,
    required int start,
    required int end,
    required ClassKind kind,
  }) => ClassEntry(
    key: key,
    day: day,
    start: start,
    end: end,
    code: code,
    name: name,
    kind: kind,
    tag: tag,
    room: room,
  );

  Map<String, dynamic> toJson() => {
    'key': key,
    'day': day,
    'start': start,
    'end': end,
    'code': code,
    'name': name,
    'kind': kind.name,
    'tag': tag,
    'room': room,
  };

  factory ClassEntry.fromJson(Map<String, dynamic> json) => ClassEntry(
    key: json['key'] as String,
    day: json['day'] as int,
    start: json['start'] as int,
    end: json['end'] as int,
    code: json['code'] as String,
    name: json['name'] as String,
    kind: ClassKind.parse(json['kind'] as String?),
    tag: json['tag'] as String?,
    room: json['room'] as String?,
  );
}

class GroupSummary {
  final String id;
  final String label;

  const GroupSummary({required this.id, required this.label});
}

class ProgrammeEntry {
  final String code;
  final String file;
  final List<GroupSummary> groups;

  const ProgrammeEntry({
    required this.code,
    required this.file,
    required this.groups,
  });
}

class SemesterEntry {
  final String id;
  final String label;

  /// Fingerprint of the XML export this semester was built from, if recorded.
  final String? sourceSha256;
  final List<ProgrammeEntry> programmes;

  const SemesterEntry({
    required this.id,
    required this.label,
    this.sourceSha256,
    required this.programmes,
  });

  ProgrammeEntry? programme(String code) =>
      programmes.where((p) => p.code == code).firstOrNull;
}

class TimetableIndex {
  final List<SemesterEntry> semesters;

  const TimetableIndex(this.semesters);

  factory TimetableIndex.fromJson(Map<String, dynamic> json) {
    _checkSchema(json);
    return TimetableIndex([
      for (final s in json['semesters'] as List)
        SemesterEntry(
          id: s['id'] as String,
          label: s['label'] as String,
          sourceSha256: s['sourceSha256'] as String?,
          programmes: [
            for (final p in s['programmes'] as List)
              ProgrammeEntry(
                code: p['code'] as String,
                file: p['file'] as String,
                groups: [
                  for (final g in p['groups'] as List)
                    GroupSummary(
                      id: g['id'] as String,
                      label: g['label'] as String,
                    ),
                ],
              ),
          ],
        ),
    ]);
  }

  SemesterEntry? semester(String id) =>
      semesters.where((s) => s.id == id).firstOrNull;
}

class GroupTimetable {
  final String id;
  final String label;
  final List<ClassEntry> classes;

  const GroupTimetable({
    required this.id,
    required this.label,
    required this.classes,
  });

  /// Reads one programme file and returns its groups.
  static List<GroupTimetable> listFromJson(Map<String, dynamic> json) {
    _checkSchema(json);
    return [
      for (final g in json['groups'] as List)
        GroupTimetable(
          id: g['id'] as String,
          label: g['label'] as String,
          classes: [
            for (final c in g['classes'] as List)
              ClassEntry.fromJson(c as Map<String, dynamic>),
          ],
        ),
    ];
  }
}

/// The person's chosen group, kept as three plain strings in preferences.
typedef TimetableSelection = ({
  String semesterId,
  String programme,
  String groupId,
});

/// The choice of a timetable with no official group: the person adds every
/// class. Its parts are not empty and hold no `|`, so it is saved, shared and
/// imported like any other choice, and no official semester, programme or group
/// has these ids.
const TimetableSelection kBlankSelection = (
  semesterId: 'blank',
  programme: 'blank',
  groupId: 'blank',
);

bool isBlankSelection(TimetableSelection? selection) =>
    selection == kBlankSelection;

/// What a blank timetable starts from: no classes.
const GroupTimetable kBlankGroup = GroupTimetable(
  id: 'blank',
  label: '',
  classes: [],
);
