import 'package:material_ui/material_ui.dart';

import 'package:the_blue_pocket/core/widgets/pill_bar.dart';

class ZoneSelector extends StatelessWidget {
  final List<String> zones;
  final String selectedZone;
  final String Function(String zone) labelFor;
  final ValueChanged<String> onSelected;

  const ZoneSelector({
    super.key,
    required this.zones,
    required this.selectedZone,
    required this.labelFor,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return PillBar<String>(
      selected: selectedZone,
      onSelected: onSelected,
      options: [
        for (final zone in zones)
          PillOption(value: zone, label: labelFor(zone)),
      ],
    );
  }
}
