import 'dart:async' show unawaited;
import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart' show FilePicker, FileType;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import 'package:the_blue_pocket/core/widgets/app_snack_bar.dart';
import 'package:the_blue_pocket/core/widgets/glass/glass_overlays.dart';
import 'package:the_blue_pocket/features/timetable/data/timetable_models.dart'
    show isBlankSelection;
import 'package:the_blue_pocket/features/timetable/providers/timetable_overrides_provider.dart';
import 'package:the_blue_pocket/features/timetable/providers/timetable_providers.dart';
import 'package:the_blue_pocket/features/timetable/timetable_share.dart';
import 'package:the_blue_pocket/features/timetable/widgets/timetable_labels.dart';
import 'package:the_blue_pocket/l10n/locale_provider.dart';

const _fileName = 'blue-pocket-timetable.json';

/// Picks one file, or null if the person backs out. Replaceable in tests.
typedef PickTimetableFile = Future<XFile?> Function();

/// The file for the chosen group and the person's changes to it, or null when
/// no group is chosen.
Uint8List? _timetableBytes(ProviderContainer container) {
  final selection = container.read(timetableSelectionProvider);
  if (selection == null) return null;
  return Uint8List.fromList(
    utf8.encode(
      encodeSharedTimetable(
        selection,
        container.read(timetableOverridesProvider),
      ),
    ),
  );
}

/// Sends the chosen group and the person's changes to it to another student,
/// as a small file, through the system share sheet.
Future<void> shareTimetable(BuildContext context) async {
  final container = ProviderScope.containerOf(context, listen: false);
  final messenger = ScaffoldMessenger.of(context);
  final scheme = Theme.of(context).colorScheme;
  final t = container.read(translationProvider);
  final bytes = _timetableBytes(container);
  if (bytes == null) return;
  final box = context.findRenderObject() as RenderBox?;
  final origin = box == null ? null : box.localToGlobal(Offset.zero) & box.size;
  try {
    await SharePlus.instance.share(
      ShareParams(
        files: [
          XFile.fromData(bytes, mimeType: 'application/json', name: _fileName),
        ],
        fileNameOverrides: const [_fileName],
        subject: t('timetable_share_subject'),
        sharePositionOrigin: origin,
      ),
    );
  } catch (e, st) {
    debugPrint('Sharing the timetable failed: $e\n$st');
    showAppSnackBar(messenger, scheme, t('timetable_share_failed'));
  }
}

/// Writes the file where the person chooses, and returns where, or null if they
/// back out. Replaceable in tests.
typedef SaveTimetableFile = Future<Uri?> Function(String name, Uint8List bytes);

Future<Uri?> _saveWithPicker(String name, Uint8List bytes) =>
    FilePicker.saveFile(
      fileName: name,
      bytes: bytes,
      mimeType: 'application/json',
    );

/// Saves the same file as [shareTimetable] to the phone, for the many phones
/// whose share sheet has no "save" entry.
Future<void> saveTimetable(
  BuildContext context, {
  SaveTimetableFile save = _saveWithPicker,
}) async {
  final container = ProviderScope.containerOf(context, listen: false);
  final messenger = ScaffoldMessenger.of(context);
  final scheme = Theme.of(context).colorScheme;
  final t = container.read(translationProvider);
  final bytes = _timetableBytes(container);
  if (bytes == null) return;
  try {
    final saved = await save(_fileName, bytes);
    if (saved != null) {
      showAppSnackBar(messenger, scheme, t('timetable_save_done'));
    }
  } catch (e, st) {
    debugPrint('Saving the timetable failed: $e\n$st');
    showAppSnackBar(messenger, scheme, t('timetable_save_failed'));
  }
}

/// [importTimetable] for a file the app already holds, such as one another app
/// opened with Blue Pocket. The platform sends nothing for a file it could not
/// read, so empty bytes report as a failed read.
Future<void> importTimetableBytes(BuildContext context, Uint8List bytes) =>
    importTimetable(
      context,
      pick: () async => bytes.isEmpty
          ? throw const FormatException('The file is empty or unreadable')
          : XFile.fromData(bytes),
    );

/// Tracks whether a manual or incoming timetable import is active so dialogs
/// cannot stack and incoming "Open with" files wait instead of being dropped.
class TimetableImportBusyNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void setBusy(bool value) => state = value;
}

final timetableImportBusyProvider =
    NotifierProvider<TimetableImportBusyNotifier, bool>(
      TimetableImportBusyNotifier.new,
    );

/// Picks one file using `file_picker`, or null if the person backs out.
Future<XFile?> _pickWithFilePicker() async {
  final picked = await FilePicker.pickFile(type: FileType.any);
  return picked?.xFile;
}

/// Reads at most [maxBytes] from [file], returning null if it exceeds the cap
/// without loading an oversized file into memory.
Future<Uint8List?> _readCappedBytes(XFile file, int maxBytes) async {
  final builder = BytesBuilder(copy: false);
  await for (final chunk in file.openRead()) {
    builder.add(chunk);
    if (builder.length > maxBytes) return null;
  }
  return builder.takeBytes();
}

/// Reads a timetable file from another student, shows what is in it, and on
/// confirmation makes it the person's timetable, replacing the current one and
/// its changes. Nothing changes unless the file passes every check.
Future<void> importTimetable(
  BuildContext context, {
  PickTimetableFile pick = _pickWithFilePicker,
}) async {
  final container = ProviderScope.containerOf(context, listen: false);
  if (container.read(timetableImportBusyProvider)) return;
  container.read(timetableImportBusyProvider.notifier).setBusy(true);
  try {
    await _importTimetableImpl(context, container: container, pick: pick);
  } finally {
    container.read(timetableImportBusyProvider.notifier).setBusy(false);
  }
}

Future<void> _importTimetableImpl(
  BuildContext context, {
  required ProviderContainer container,
  PickTimetableFile pick = _pickWithFilePicker,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  final scheme = Theme.of(context).colorScheme;
  final t = container.read(translationProvider);
  void fail(String key) => showAppSnackBar(messenger, scheme, t(key));

  final usedDefaultPicker = identical(pick, _pickWithFilePicker);
  final SharedTimetable shared;
  final String summary;
  try {
    final file = await pick();
    if (file == null) return;
    final bytes = await _readCappedBytes(file, kShareMaxBytes);
    if (bytes == null) {
      fail('timetable_import_too_big');
      return;
    }
    final String text;
    try {
      text = utf8.decode(bytes);
    } on FormatException {
      // Not valid UTF-8, so not a text file at all.
      fail('timetable_import_not_a_timetable');
      return;
    }
    shared = decodeSharedTimetable(text);

    if (isBlankSelection(shared.selection)) {
      // No official group, so there is nothing to edit or remove.
      if (shared.changes.edits.isNotEmpty || shared.changes.hidden.isNotEmpty) {
        fail('timetable_import_invalid');
        return;
      }
      summary = t('timetable_import_confirm_blank', {
        'added': '${shared.changes.added.length}',
      });
    } else {
      // The file names an official group; this app must have it.
      final index = await container.read(timetableIndexProvider.future);
      final semester = index.semester(shared.selection.semesterId);
      final programme = semester?.programme(shared.selection.programme);
      final groups = programme == null
          ? null
          : await container.read(
              programmeGroupsProvider(programme.file).future,
            );
      final group = groups
          ?.where((g) => g.id == shared.selection.groupId)
          .firstOrNull;
      if (semester == null || group == null) {
        fail('timetable_import_unknown_group');
        return;
      }
      if (!changesApplySanely(group.classes, shared.changes)) {
        fail('timetable_import_invalid');
        return;
      }
      summary = t('timetable_import_confirm_body', {
        'group': group.label,
        'semester': semesterLabel(t, semester),
        'changes': '${shared.changes.groupBoundCount}',
        'added': '${shared.changes.added.length}',
      });
    }
  } on TimetableShareException catch (e) {
    fail(switch (e.problem) {
      TimetableShareProblem.notATimetable => 'timetable_import_not_a_timetable',
      TimetableShareProblem.newerVersion => 'timetable_import_newer',
      TimetableShareProblem.tooLarge => 'timetable_import_too_big',
      TimetableShareProblem.invalid => 'timetable_import_invalid',
    });
    return;
  } catch (e, st) {
    debugPrint('Reading the timetable file failed: $e\n$st');
    fail('timetable_import_read_failed');
    return;
  } finally {
    if (usedDefaultPicker) {
      unawaited(FilePicker.clearTemporaryFiles().catchError((_) {}));
    }
  }

  if (!context.mounted) return;
  // Only losing changes is worth the warning colour; a bare group is not.
  final losingChanges = !container.read(timetableOverridesProvider).isEmpty;
  final replacing =
      losingChanges || container.read(timetableSelectionProvider) != null;
  final changes = shared.changes;
  final confirmed = await showGlassConfirmDialog(
    context,
    title: t('timetable_import_confirm_title'),
    body: [summary, if (replacing) t('timetable_import_replaces')].join('\n\n'),
    confirmLabel: t('timetable_import_confirm'),
    cancelLabel: t('action_cancel'),
    destructive: losingChanges,
  );
  if (!confirmed) return;

  await container
      .read(timetableOverridesProvider.notifier)
      .replaceTimetable(shared.selection, changes);
  showAppSnackBar(messenger, scheme, t('timetable_import_done'));
}
