import 'package:flutter/widgets.dart';

/// Helpers for layouts that must keep working at any system font size.
///
/// Rather than switching layout at a fixed scale factor (which breaks as soon
/// as a translation is a little longer), these measure the real text with the
/// real [TextScaler], locale and text direction and answer "does it fit?".
/// Text is measured exactly the way a [Text] widget would lay it out, so the
/// answer matches what is drawn.

bool prefersReducedMotion(BuildContext context) =>
    MediaQuery.disableAnimationsOf(context);

/// [style] merged over the ambient [DefaultTextStyle], which is what a [Text]
/// widget inherits. Without this, measured widths use a different font family
/// than the one drawn.
TextStyle resolveTextStyle(BuildContext context, TextStyle style) =>
    DefaultTextStyle.of(context).style.merge(style);

TextPainter _layout(
  BuildContext context,
  String text,
  TextStyle style, {
  required int? maxLines,
  required double maxWidth,
  TextScaler? scaler,
}) {
  return TextPainter(
    text: TextSpan(text: text, style: resolveTextStyle(context, style)),
    maxLines: maxLines,
    textDirection: Directionality.of(context),
    textScaler: scaler ?? MediaQuery.textScalerOf(context),
    locale: Localizations.maybeLocaleOf(context),
  )..layout(maxWidth: maxWidth);
}

double measureTextWidth(
  BuildContext context,
  String text,
  TextStyle style, {
  TextScaler? scaler,
}) {
  final painter = _layout(
    context,
    text,
    style,
    maxLines: 1,
    maxWidth: double.infinity,
    scaler: scaler,
  );
  // Round up so sub-pixel differences never turn "fits" into a wrap.
  final width = painter.width.ceilToDouble();
  painter.dispose();
  return width;
}

/// Height of one line of [style] at the current (or given) text scale.
///
/// Includes a CJK glyph so the CJK fallback font's taller line box is counted.
double measureLineHeight(
  BuildContext context,
  TextStyle style, {
  String text = 'Ag\u6C49',
  TextScaler? scaler,
}) {
  final painter = _layout(
    context,
    text,
    style,
    maxLines: 1,
    maxWidth: double.infinity,
    scaler: scaler,
  );
  final height = painter.height;
  painter.dispose();
  return height;
}

bool textFitsLines(
  BuildContext context,
  String text,
  TextStyle style,
  double maxWidth, {
  int maxLines = 1,
  TextScaler? scaler,
}) {
  if (!maxWidth.isFinite) return true;
  if (maxWidth <= 0) return false;

  final painter = _layout(
    context,
    text,
    style,
    maxLines: maxLines,
    maxWidth: maxWidth,
    scaler: scaler,
  );
  final fits = !painter.didExceedMaxLines;
  painter.dispose();
  return fits;
}

/// A piece of text that has to fit for a layout variant to be acceptable.
class FitProbe {
  final String text;
  final TextStyle style;

  /// Width taken by everything around the text (padding, icons, gaps).
  final double chrome;

  final int maxLines;

  const FitProbe(this.text, this.style, {this.chrome = 0, this.maxLines = 1});
}

bool allProbesFit(
  BuildContext context,
  Iterable<FitProbe> probes,
  double availableWidth,
) {
  for (final probe in probes) {
    final textWidth = availableWidth - probe.chrome;
    if (!textFitsLines(
      context,
      probe.text,
      probe.style,
      textWidth,
      maxLines: probe.maxLines,
    )) {
      return false;
    }
  }
  return true;
}
