import 'package:material_ui/material_ui.dart';

import 'package:the_blue_pocket/core/theme/uni_map_colors.dart';
import 'package:the_blue_pocket/features/hub/hub_links.dart';
import 'package:the_blue_pocket/l10n/l10n.dart';

/// A picture of the iOS Quick Links widget (medium size), so people know what to look
/// for in the widget gallery. Decorative: the section text carries the meaning.
class QuickLinksPreview extends StatelessWidget {
  /// The portals the widget will show first (at most four are drawn).
  final List<PortalLink> links;

  const QuickLinksPreview({super.key, required this.links});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final shown = links.take(4).toList();
    final rows = (shown.length / 2).ceil();

    // An illustration of the widget, so it keeps a sensible size at 200% text.
    return MediaQuery(
      data: MediaQuery.of(context).copyWith(
        textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.2),
      ),
      child: ExcludeSemantics(
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [UniMapColors.primaryNavy, UniMapColors.primaryBlue],
            ),
          ),
          child: Column(
            children: [
              for (var row = 0; row < rows; row++) ...[
                if (row > 0) const SizedBox(height: 8),
                Row(
                  children: [
                    for (var col = 0; col < 2; col++) ...[
                      if (col > 0) const SizedBox(width: 8),
                      Expanded(
                        child: row * 2 + col < shown.length
                            ? _tile(l10n, shown[row * 2 + col])
                            : const SizedBox.shrink(),
                      ),
                    ],
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _tile(AppLocalizations l10n, PortalLink link) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        color: Colors.white.withValues(alpha: 0.14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.24)),
      ),
      child: Row(
        children: [
          Container(
            width: 26,
            height: 26,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: UniMapColors.accentGold.withValues(alpha: 0.28),
            ),
            child: Icon(link.icon, size: 15, color: Colors.white),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              link.title(l10n),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
