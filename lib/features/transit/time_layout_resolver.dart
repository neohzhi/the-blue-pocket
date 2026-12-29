import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'package:the_blue_pocket/core/utils/text_scale.dart';
import 'package:the_blue_pocket/features/transit/data/route_models.dart';
import 'package:the_blue_pocket/features/transit/time_layout.dart';
import 'package:the_blue_pocket/features/transit/widgets/bus_sequence_card.dart';
import 'package:the_blue_pocket/features/transit/widgets/stop_row.dart';
import 'package:the_blue_pocket/l10n/l10n.dart';

/// How many lines the text beside a time may wrap to before the time is moved
/// below it: (stop name lines, header badge lines). Tried in order, so the
/// time only stays at the right with more wrapping when the tidier option
/// does not fit.
const List<(int, int)> _kWrapTiers = [(2, 1), (3, 2), (4, 2)];

// Card padding (18 + 18) and border (1 + 1) around the header.
const double _kCardInnerChrome = 36 + 2 * 1.0;
const double _kStopRowBorder = 0;

/// Picks one [TimeLayout] for the whole schedule section.
///
/// Times keep the user's full text size. To keep them at the right, the badge
/// and the stop names are allowed to wrap onto more lines, step by step; only
/// when even that does not fit do all times move below their labels. Every
/// text that could be shown (all badge labels, all times of both buses, all
/// stop names) has to fit, so the answer does not change as buses roll over or
/// a bus completes.
TimeLayout resolveTimeLayout(
  BuildContext context, {
  required double sectionWidth,
  required List<String> badgeLabels,
  required List<TimeOfDay> departures,
  required List<RouteStop> stops,
  required AppLocalizations l10n,
  required String Function(TimeOfDay) formatTime,
  String? countdownSample,
}) {
  if (!sectionWidth.isFinite || departures.isEmpty) return TimeLayout.natural;

  final headerWidth = sectionWidth - _kCardInnerChrome;
  final stopWidth = headerWidth - _kStopRowBorder;

  final stopTimes = {
    for (final d in departures)
      for (final s in stops)
        formatTime(addMinutesToTimeOfDay(d, s.offsetMinutes)),
  };
  final stopNames = {for (final s in stops) s.localizedName(l10n)};

  double widest(Iterable<String> texts, TextStyle style) {
    var width = 0.0;
    for (final text in texts) {
      width = math.max(width, measureTextWidth(context, text, style));
    }
    return width;
  }

  final headerTimeWidth = countdownSample != null
      ? measureTextWidth(
          context,
          countdownSample,
          BusSequenceCard.countdownStyle,
        )
      : 0.0;
  final stopTimeWidth = widest(stopTimes, StopRow.timeStyle);

  bool fits(int nameLines, int badgeLines) {
    // Header: the badge gets whatever the time leaves, wrapping if needed.
    final badgeTextWidth =
        headerWidth -
        headerTimeWidth -
        BusSequenceCard.headerGap -
        BusSequenceCard.badgeChrome;
    for (final label in badgeLabels) {
      if (!textFitsLines(
        context,
        label,
        BusSequenceCard.badgeStyle,
        badgeTextWidth,
        maxLines: badgeLines,
      )) {
        return false;
      }
    }

    // Stop rows: the name gets whatever the time, dot and chevron leave.
    final nameWidth =
        stopWidth -
        (StopRow.dotSize + StopRow.gutterGap) -
        (StopRow.timeGap + stopTimeWidth) -
        (StopRow.chevronGap + StopRow.chevronSize);
    for (final name in stopNames) {
      if (!textFitsLines(
        context,
        name,
        StopRow.nameStyle,
        nameWidth,
        maxLines: nameLines,
      )) {
        return false;
      }
    }
    return true;
  }

  for (final (nameLines, badgeLines) in _kWrapTiers) {
    if (fits(nameLines, badgeLines)) return TimeLayout.natural;
  }

  return const TimeLayout(stacked: true);
}
