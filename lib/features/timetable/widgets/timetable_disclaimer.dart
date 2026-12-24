import 'package:material_ui/material_ui.dart';

import 'package:the_blue_pocket/l10n/locale_provider.dart';

/// Says the timetable follows the official one and can change, so a class
/// that moved is checked against the source rather than blamed on the app.
class TimetableDisclaimer extends StatelessWidget {
  final Translate t;

  const TimetableDisclaimer({super.key, required this.t});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Semantics(
        container: true,
        label: t('timetable_disclaimer'),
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
                  t('timetable_disclaimer'),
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
