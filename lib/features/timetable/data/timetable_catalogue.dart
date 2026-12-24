import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import 'package:the_blue_pocket/features/timetable/data/timetable_models.dart';

const String _dir = 'assets/timetable';

Future<Map<String, dynamic>> _readJson(String file) async =>
    jsonDecode(await rootBundle.loadString('$_dir/$file'))
        as Map<String, dynamic>;

Future<TimetableIndex> loadTimetableIndex() async =>
    TimetableIndex.fromJson(await _readJson('index.json'));

Future<List<GroupTimetable>> loadProgrammeGroups(String file) async =>
    GroupTimetable.listFromJson(await _readJson(file));
