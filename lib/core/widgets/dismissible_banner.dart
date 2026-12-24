import 'package:material_ui/material_ui.dart';

import 'package:the_blue_pocket/core/widgets/glass/glass_card.dart';

/// Dismissible info note: glass card, info icon, small body text and a close button
/// in the top-end corner. This is the Student Hub's top banner, shared so any screen
/// can show the same note.
///
/// The close button is drawn exactly where it always was, but its tap area is a full
/// 48 dp (Material and iOS minimum), and the card is never shorter than that, so the
/// button can't hang outside a one-line note.
class DismissibleBanner extends StatelessWidget {
  final String message;

  /// Tooltip and spoken name of the close button.
  final String dismissLabel;
  final VoidCallback onDismiss;

  const DismissibleBanner({
    super.key,
    required this.message,
    required this.dismissLabel,
    required this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return GlassCard(
      borderRadius: 16,
      enableBlur: false,
      padding: EdgeInsets.zero,
      child: Stack(
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(14, 12, 40, 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.info_outline, size: 18, color: scheme.primary),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      message,
                      style: TextStyle(
                        color: scheme.onSurfaceVariant,
                        fontSize: 13,
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          // 48 dp target whose icon sits 24 dp from the top and end edges.
          PositionedDirectional(
            top: 0,
            end: 0,
            child: Tooltip(
              message: dismissLabel,
              child: InkWell(
                borderRadius: BorderRadius.circular(24),
                onTap: onDismiss,
                child: SizedBox(
                  width: 48,
                  height: 48,
                  child: Center(
                    child: Icon(
                      Icons.close,
                      size: 18,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
