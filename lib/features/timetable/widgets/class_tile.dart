import 'package:material_ui/material_ui.dart';

import 'package:the_blue_pocket/core/widgets/glass/glass_card.dart';
import 'package:the_blue_pocket/features/timetable/data/timetable_models.dart';
import 'package:the_blue_pocket/features/timetable/widgets/timetable_labels.dart';
import 'package:the_blue_pocket/l10n/locale_provider.dart';

class ClassTile extends StatelessWidget {
  final ClassEntry entry;
  final Translate t;

  const ClassTile({super.key, required this.entry, required this.t});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final range = timeRange(context, entry);
    final kind = kindLabel(t, entry.kind);
    final room = entry.room == null
        ? null
        : t('timetable_room', {'room': entry.room!});
    final detail = [range, ?kind].join(' · ');

    return Semantics(
      container: true,
      excludeSemantics: true,
      label: [entry.name, detail, ?room].join(', '),
      child: GlassCard(
        enableBlur: false,
        borderRadius: 16,
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(kindIcon(entry.kind), color: theme.colorScheme.primary),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    entry.name,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    detail,
                    style: theme.textTheme.bodyMedium?.copyWith(color: muted),
                  ),
                  if (room != null)
                    Text(
                      room,
                      style: theme.textTheme.bodyMedium?.copyWith(color: muted),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
