import 'dart:convert';
import 'dart:io' show File;
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart' show FilePicker;
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform;
import 'package:material_ui/material_ui.dart';
import 'package:open_file/open_file.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import 'package:the_blue_pocket/core/widgets/app_snack_bar.dart';
import 'package:the_blue_pocket/features/timetable/calendar_export.dart';
import 'package:the_blue_pocket/features/timetable/data/timetable_models.dart';
import 'package:the_blue_pocket/l10n/locale_provider.dart';
import 'package:the_blue_pocket/shared/campus/time_provider.dart';

const _fileName = 'timetable.ics';
const _mimeType = 'text/calendar';

/// Opens the calendar file in the person's calendar app. False when no app
/// takes it. Replaceable in tests.
typedef OpenCalendarFile = Future<bool> Function(Uint8List bytes);

/// Writes the calendar file where the person chooses, and returns where, or
/// null if they back out. Replaceable in tests.
typedef SaveCalendarFile = Future<Uri?> Function(String name, Uint8List bytes);

Future<bool> _openInCalendarApp(Uint8List bytes) async {
  final dir = await getTemporaryDirectory();
  final file = File('${dir.path}/$_fileName');
  await file.writeAsBytes(bytes, flush: true);
  final result = await OpenFile.open(file.path, type: _mimeType);
  return result.type == ResultType.done;
}

Future<Uri?> _saveToDevice(String name, Uint8List bytes) =>
    FilePicker.saveFile(fileName: name, bytes: bytes, mimeType: _mimeType);

/// Adds the classes to the person's calendar. Each class repeats weekly from
/// its next occurrence with no end: the timetable has no semester dates, and
/// the person ends the series in their calendar app.
///
/// Android opens the file straight in the calendar app, and if none takes it,
/// offers to save it, because a share sheet has neither. iOS uses the share
/// sheet, which lists Calendar.
Future<void> addTimetableToCalendar(
  BuildContext context, {
  required List<ClassEntry> classes,
  required Translate t,
  OpenCalendarFile open = _openInCalendarApp,
  SaveCalendarFile save = _saveToDevice,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  final scheme = Theme.of(context).colorScheme;
  final now = toCampusTime(DateTime.now());
  final box = context.findRenderObject() as RenderBox?;
  final origin = box == null ? null : box.localToGlobal(Offset.zero) & box.size;
  try {
    final bytes = Uint8List.fromList(
      utf8.encode(
        buildTimetableCalendar(
          classes: classes,
          name: t('timetable_title'),
          startDate: DateTime.utc(now.year, now.month, now.day),
          stamp: DateTime.now().toUtc(),
          describe: (c) => c.tag,
        ),
      ),
    );
    if (defaultTargetPlatform != TargetPlatform.android) {
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile.fromData(bytes, mimeType: _mimeType, name: _fileName)],
          fileNameOverrides: const [_fileName],
          subject: t('timetable_title'),
          sharePositionOrigin: origin,
        ),
      );
      return;
    }
    if (await open(bytes)) return;
    if (await save(_fileName, bytes) != null) {
      showAppSnackBar(messenger, scheme, t('timetable_save_done'));
    }
  } catch (e, st) {
    debugPrint('Adding the timetable to the calendar failed: $e\n$st');
    showAppSnackBar(messenger, scheme, t('calendar_export_failed'));
  }
}
