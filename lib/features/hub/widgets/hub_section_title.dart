import 'package:material_ui/material_ui.dart';

/// Bold heading above a group of hub links.
class HubSectionTitle extends StatelessWidget {
  final String text;
  final Color color;

  const HubSectionTitle({super.key, required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: color),
    );
  }
}
