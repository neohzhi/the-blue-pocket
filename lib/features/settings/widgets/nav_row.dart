import 'package:material_ui/material_ui.dart';

import 'package:the_blue_pocket/core/widgets/grouped_rows.dart';
import 'package:the_blue_pocket/features/settings/settings_constants.dart';

class NavRow extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final VoidCallback onTap;

  /// Optional badge shown before the chevron.
  final Widget? trailing;

  /// Extra screen-reader hint.
  final String? hint;

  const NavRow({
    super.key,
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.onTap,
    this.trailing,
    this.hint,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return MergeSemantics(
      child: Semantics(
        button: true,
        label: label,
        hint: hint,
        onTap: onTap,
        child: InkWell(
          onTap: onTap,
          excludeFromSemantics: true,
          child: Container(
            constraints: const BoxConstraints(minHeight: kSettingsRowHeight),
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                RowIconBadge(icon: icon, color: iconColor),
                const SizedBox(width: 16),
                Expanded(
                  child: ExcludeSemantics(
                    child: Text(
                      label,
                      style: TextStyle(
                        fontWeight: FontWeight.w500,
                        fontSize: 15.5,
                        color: scheme.onSurface,
                      ),
                    ),
                  ),
                ),
                if (trailing != null) ...[
                  ExcludeSemantics(child: trailing!),
                  const SizedBox(width: 8),
                ],
                ExcludeSemantics(
                  child: Icon(
                    Icons.chevron_right,
                    color: scheme.onSurfaceVariant.withValues(alpha: 0.6),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
