import 'package:material_ui/material_ui.dart';

import 'package:the_blue_pocket/core/widgets/glass/glass_card.dart';

/// A dismissible info note, styled like the Student Hub's top banner.
///
/// Same look (glass card, info icon, small body text, close button in the corner).
/// The one difference is the close button, which is a full 48 dp target with the
/// dismiss label as its tooltip and spoken name, so the screen passes the Material
/// and iOS minimum tap-target guidelines.
class DismissibleNote extends StatelessWidget {
  final String message;
  final String dismissLabel;
  final VoidCallback onDismiss;

  const DismissibleNote({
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
          // Never shorter than the close button, however short the message.
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 52, 12),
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
          Positioned(
            top: 0,
            right: 0,
            child: IconButton(
              onPressed: onDismiss,
              tooltip: dismissLabel,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints.tightFor(width: 48, height: 48),
              iconSize: 18,
              color: scheme.onSurfaceVariant,
              icon: const Icon(Icons.close),
            ),
          ),
        ],
      ),
    );
  }
}
