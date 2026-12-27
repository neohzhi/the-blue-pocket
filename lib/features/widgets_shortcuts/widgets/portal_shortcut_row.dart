import 'package:material_ui/material_ui.dart';

import 'package:the_blue_pocket/core/theme/uni_map_colors.dart';
import 'package:the_blue_pocket/core/utils/text_scale.dart';
import 'package:the_blue_pocket/core/widgets/grouped_rows.dart';
import 'package:the_blue_pocket/features/hub/portal_shortcut_actions.dart';

const TextStyle _titleStyle = TextStyle(
  fontWeight: FontWeight.w500,
  fontSize: 15.5,
);
const TextStyle _addStyle = TextStyle(
  fontSize: 13,
  fontWeight: FontWeight.w700,
);
const TextStyle _addedStyle = TextStyle(
  fontSize: 13,
  fontWeight: FontWeight.w600,
);

/// One portal in the Widgets & Shortcuts list, with its add / adding / added control.
///
/// Same structure as the app's other settings rows (one merged, labelled button for
/// screen readers; text and icons excluded from the tree), and the layout adapts by
/// measuring the real text rather than switching at a fixed font scale: the control
/// sits beside the title when both fit, and drops under it when they don't.
class PortalShortcutRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final PortalShortcutButtonState state;
  final bool enabled;
  final String addLabel;
  final String addedLabel;

  /// Full spoken label, e.g. "Add URLearn to Home Screen".
  final String semanticLabel;
  final VoidCallback onTap;

  const PortalShortcutRow({
    super.key,
    required this.icon,
    required this.title,
    required this.state,
    this.enabled = true,
    required this.addLabel,
    required this.addedLabel,
    required this.semanticLabel,
    required this.onTap,
  });

  bool get _awaiting => state == PortalShortcutButtonState.awaiting;
  bool get _added => state == PortalShortcutButtonState.added;
  bool get _interactive => enabled && !_awaiting;

  /// Width the control needs, measured with the user's text scale.
  double _trailingWidth(BuildContext context) {
    if (_awaiting) return 20;
    if (_added) {
      return 18 + 6 + measureTextWidth(context, addedLabel, _addedStyle);
    }
    // Horizontal padding (14 + 14) plus the 1 dp border either side.
    return 30 + measureTextWidth(context, addLabel, _addStyle);
  }

  Widget _trailing(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    if (_awaiting) {
      // Reduced motion: a still icon instead of a spinner.
      return prefersReducedMotion(context)
          ? Icon(Icons.hourglass_top_rounded, size: 20, color: scheme.primary)
          : SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: scheme.primary,
              ),
            );
    }

    if (_added) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.check_circle_rounded, size: 18, color: scheme.primary),
          const SizedBox(width: 6),
          // onSurface rather than primary: primary on dark surfaces is under 4.5:1.
          Text(
            addedLabel,
            style: _addedStyle.copyWith(color: scheme.onSurface),
          ),
        ],
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: scheme.primary.withValues(alpha: 0.15),
        // The border carries the "this is a button" cue; the text stays onSurface.
        border: Border.all(color: scheme.primary.withValues(alpha: 0.6)),
      ),
      child: Text(addLabel, style: _addStyle.copyWith(color: scheme.onSurface)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    final heading = ExcludeSemantics(
      child: Text(title, style: _titleStyle.copyWith(color: scheme.onSurface)),
    );

    return MergeSemantics(
      child: Semantics(
        button: true,
        enabled: _interactive,
        label: semanticLabel,
        onTap: _interactive ? onTap : null,
        child: InkWell(
          onTap: _interactive ? onTap : null,
          excludeFromSemantics: true,
          child: Opacity(
            opacity: _interactive || _awaiting ? 1.0 : 0.55,
            child: Container(
              constraints: const BoxConstraints(minHeight: kSettingsRowHeight),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  // Row chrome: icon badge (36) + gap (16) + gap before the control (12).
                  final room =
                      constraints.maxWidth -
                      36 -
                      16 -
                      12 -
                      _trailingWidth(context);
                  final inline = textFitsLines(
                    context,
                    title,
                    _titleStyle,
                    room,
                    maxLines: 2,
                  );

                  final trailing = ExcludeSemantics(child: _trailing(context));
                  final badge = RowIconBadge(
                    icon: icon,
                    color: UniMapColors.primaryBlue,
                  );

                  if (inline) {
                    return Row(
                      children: [
                        badge,
                        const SizedBox(width: 16),
                        Expanded(child: heading),
                        const SizedBox(width: 12),
                        trailing,
                      ],
                    );
                  }

                  // Too tight beside the title: the control moves under it.
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      badge,
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: heading,
                            ),
                            const SizedBox(height: 8),
                            trailing,
                          ],
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
