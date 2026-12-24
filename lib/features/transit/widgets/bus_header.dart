import 'package:material_ui/material_ui.dart';

/// Badge and optional trailing countdown: side by side when both fit on one
/// line, stacked otherwise so neither is squeezed.
class BusHeader extends StatelessWidget {
  final bool stacked;
  final Widget badge;
  final Widget? time;

  const BusHeader({
    super.key,
    required this.stacked,
    required this.badge,
    this.time,
  });

  @override
  Widget build(BuildContext context) {
    if (time == null) return badge;

    if (stacked) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [badge, const SizedBox(height: 8), time!],
      );
    }

    // The badge is Flexible so a long translation yields before the countdown.
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(child: badge),
        const SizedBox(width: 8),
        time!,
      ],
    );
  }
}
