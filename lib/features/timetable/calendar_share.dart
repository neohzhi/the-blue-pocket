import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import 'package:the_blue_pocket/core/widgets/app_snack_bar.dart';
import 'package:the_blue_pocket/features/timetable/calendar_export.dart';
import 'package:the_blue_pocket/features/timetable/data/timetable_models.dart';
import 'package:the_blue_pocket/l10n/locale_provider.dart';
import 'package:the_blue_pocket/shared/campus/time_provider.dart';

const _fileName = 'timetable.ics';

/// Hands the classes to the system share sheet as a calendar file. Each class
/// repeats weekly from its next occurrence with no end: the timetable has no
/// semester dates, and the person ends the series in their calendar app.
Future<void> shareTimetableCalendar(
  BuildContext context, {
  required List<ClassEntry> classes,
  required Translate t,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  final scheme = Theme.of(context).colorScheme;
  final now = toCampusTime(DateTime.now());
  final box = context.findRenderObject() as RenderBox?;
  final origin = box == null ? null : box.localToGlobal(Offset.zero) & box.size;
  try {
    final ics = buildTimetableCalendar(
      classes: classes,
      name: t('timetable_title'),
      startDate: DateTime.utc(now.year, now.month, now.day),
      stamp: DateTime.now().toUtc(),
      describe: (c) => c.tag,
    );
    await SharePlus.instance.share(
      ShareParams(
        files: [
          XFile.fromData(
            utf8.encode(ics),
            mimeType: 'text/calendar',
            name: _fileName,
          ),
        ],
        fileNameOverrides: const [_fileName],
        subject: t('timetable_title'),
        sharePositionOrigin: origin,
      ),
    );
  } catch (e, st) {
    debugPrint('Sharing the timetable calendar failed: $e\n$st');
    showAppSnackBar(messenger, scheme, t('calendar_export_failed'));
  }
}
