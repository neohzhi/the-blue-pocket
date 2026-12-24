import 'package:material_ui/material_ui.dart';

import 'package:the_blue_pocket/core/widgets/glass/glass_card.dart';
import 'package:the_blue_pocket/features/timetable/data/timetable_models.dart';
import 'package:the_blue_pocket/features/timetable/widgets/timetable_labels.dart';
import 'package:the_blue_pocket/l10n/locale_provider.dart';

class ClassTile extends StatelessWidget {
  final ClassEntry entry;
  final Translate t;

  /// Opens the class for editing; null makes the tile plain information.
  final VoidCallback? onTap;

  /// Words shown after the time, such as "In progress" or "Edited".
  final List<String> notes;

  /// Tints the tile; [notes] still says why, so colour is never the only cue.
  final bool highlighted;

  /// Says the person changed or added this class, such as "Edited". It is
  /// announced by screen readers and marked by an icon, not written out.
  final String? changeNote;
  final IconData? changeIcon;

  const ClassTile({
    super.key,
    required this.entry,
    required this.t,
    this.onTap,
    this.notes = const [],
    this.highlighted = false,
    this.changeNote,
    this.changeIcon,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final kind = kindLabel(t, entry.kind);
    final detail = [timeRange(context, entry), ?kind, ...notes].join(' · ');
    final room = entry.room;
    final label = [
      entry.name,
      detail,
      if (room != null) t('timetable_room', {'room': room}),
      ?changeNote,
    ].join(', ');

    final card = GlassCard(
      enableBlur: false,
      borderRadius: 16,
      padding: const EdgeInsets.all(16),
      fillColor: highlighted
          ? theme.colorScheme.primary.withValues(alpha: 0.14)
          : null,
      onTap: onTap,
      semanticLabel: label,
      // The label above already says everything the card shows.
      child: ExcludeSemantics(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(kindIcon(entry.kind), color: theme.colorScheme.primary),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          entry.name,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      if (changeIcon != null) ...[
                        const SizedBox(width: 8),
                        Padding(
                          padding: const EdgeInsets.only(top: 3),
                          child: Icon(changeIcon, size: 16, color: muted),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    detail,
                    style: theme.textTheme.bodyMedium?.copyWith(color: muted),
                  ),
                  if (room != null) ...[
                    const SizedBox(height: 2),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Icon(
                            Icons.place_outlined,
                            size: 16,
                            color: muted,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            room,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: muted,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
    // Without a tap handler GlassCard adds no semantics, so give it its label.
    return onTap != null
        ? card
        : Semantics(container: true, label: label, child: card);
  }
}
