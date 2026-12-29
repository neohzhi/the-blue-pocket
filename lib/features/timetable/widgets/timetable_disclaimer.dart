import 'package:material_ui/material_ui.dart';

import 'package:the_blue_pocket/l10n/l10n.dart';

/// Says the timetable follows the official one and can change, so a class
/// that moved is checked against the source rather than blamed on the app.
class TimetableDisclaimer extends StatelessWidget {
  const TimetableDisclaimer({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Semantics(
        container: true,
        label: l10n.timetable_disclaimer,
        child: ExcludeSemantics(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Icon(Icons.info_outline, size: 16, color: muted),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l10n.timetable_disclaimer,
                  style: theme.textTheme.bodySmall?.copyWith(color: muted),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
