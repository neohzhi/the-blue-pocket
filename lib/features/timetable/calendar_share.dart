import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import 'package:the_blue_pocket/core/widgets/app_snack_bar.dart';
import 'package:the_blue_pocket/features/timetable/calendar_export.dart';
import 'package:the_blue_pocket/features/timetable/data/timetable_models.dart';
import 'package:the_blue_pocket/l10n/locale_provider.dart';
import 'package:the_blue_pocket/shared/campus/time_provider.dart';

const _fileName = 'timetable.ics';

/// How far ahead the date picker starts: about one semester.
const _defaultWeeks = 14;

/// Asks until which day the classes repeat (the timetable has no semester
/// dates), then hands the calendar file to the system share sheet. Does
/// nothing if the person closes the date picker.
Future<void> shareTimetableCalendar(
  BuildContext context, {
  required List<ClassEntry> classes,
  required Translate t,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  final scheme = Theme.of(context).colorScheme;
  final now = toCampusTime(DateTime.now());
  final today = DateTime.utc(now.year, now.month, now.day);

  final picked = await showDatePicker(
    context: context,
    helpText: t('calendar_export_until'),
    initialDate: today.add(const Duration(days: _defaultWeeks * 7)),
    firstDate: today,
    lastDate: today.add(const Duration(days: 366)),
  );
  if (picked == null || !context.mounted) return;

  final box = context.findRenderObject() as RenderBox?;
  final origin = box == null ? null : box.localToGlobal(Offset.zero) & box.size;
  try {
    final ics = buildTimetableCalendar(
      classes: classes,
      name: t('timetable_title'),
      startDate: today,
      until: DateTime.utc(picked.year, picked.month, picked.day),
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
