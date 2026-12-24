import 'package:material_ui/material_ui.dart';

import 'package:the_blue_pocket/core/utils/text_scale.dart';

class RouteActions extends StatelessWidget {
  final Widget? pin;
  final Widget? swap;

  /// Every label the pin button can show (pin, unpin, awaiting), so the layout
  /// is chosen for the longest one and does not jump when the state changes.
  final List<String> pinLabels;
  final String swapLabel;

  const RouteActions({
    super.key,
    this.pin,
    this.swap,
    required this.pinLabels,
    required this.swapLabel,
  });

  static const double _gap = 8;

  // Button padding (12 + 12), icon (18), icon-to-label gap (8) and a little
  // for the card border.
  static const double _buttonChrome = 12 + 12 + 18 + 8 + 2;

  static const TextStyle _labelStyle = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w600,
  );

  @override
  Widget build(BuildContext context) {
    final buttons = <Widget>[?pin, ?swap];

    return LayoutBuilder(
      builder: (context, constraints) {
        final slotWidth =
            (constraints.maxWidth - _gap * (buttons.length - 1)) /
            buttons.length;

        final sideBySide = allProbesFit(context, [
          if (pin != null)
            for (final label in pinLabels)
              FitProbe(label, _labelStyle, chrome: _buttonChrome),
          if (swap != null)
            FitProbe(swapLabel, _labelStyle, chrome: _buttonChrome),
        ], slotWidth);

        if (!sideBySide) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (int i = 0; i < buttons.length; i++) ...[
                if (i > 0) const SizedBox(height: _gap),
                buttons[i],
              ],
            ],
          );
        }

        return Row(
          children: [
            for (int i = 0; i < buttons.length; i++) ...[
              if (i > 0) const SizedBox(width: _gap),
              Expanded(child: buttons[i]),
            ],
          ],
        );
      },
    );
  }
}
