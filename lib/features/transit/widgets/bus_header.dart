import 'package:material_ui/material_ui.dart';

/// Badge and departure time: side by side when both fit on one line, stacked
/// otherwise so neither is squeezed.
class BusHeader extends StatelessWidget {
  final bool stacked;
  final Widget badge;
  final Widget time;

  const BusHeader({
    super.key,
    required this.stacked,
    required this.badge,
    required this.time,
  });

  @override
  Widget build(BuildContext context) {
    if (stacked) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [badge, const SizedBox(height: 8), time],
      );
    }

    // The badge is Flexible so a long translation truncates before the time;
    // a Spacer would cap the badge at half the free width.
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(child: badge),
        time,
      ],
    );
  }
}
