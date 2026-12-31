import 'package:material_ui/material_ui.dart';

import 'package:the_blue_pocket/core/theme/uni_map_colors.dart';
import 'package:the_blue_pocket/core/widgets/glass/glass_card.dart';
import 'package:the_blue_pocket/features/hub/hub_links.dart';
import 'package:the_blue_pocket/l10n/l10n.dart';

class EmergencyCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;

  const EmergencyCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return GlassCard(
      onTap: onTap,
      haptic: true,
      borderRadius: 16,
      enableBlur: false,
      border: Border.all(
        color: scheme.error.withValues(alpha: 0.28),
        width: 1.0,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: scheme.error.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Icon(icon, color: scheme.error, size: 19),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                    color: scheme.onSurface,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: scheme.onSurfaceVariant,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: scheme.error,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Icon(Icons.call_rounded, size: 17, color: scheme.onError),
          ),
        ],
      ),
    );
  }
}

/// Compact, high-contrast strip placed above the portal grid so campus
/// emergency numbers are reachable on first paint without scrolling.
class CompactEmergencyStrip extends StatelessWidget {
  final String title;
  final List<PortalLink> links;
  final ValueChanged<PortalLink> onTap;

  const CompactEmergencyStrip({
    super.key,
    required this.title,
    required this.links,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final baseSurface = isDark ? UniMapColors.surfaceDarkCard : Colors.white;
    final stripFill = Color.alphaBlend(
      scheme.error.withValues(alpha: isDark ? 0.14 : 0.06),
      baseSurface,
    );

    return GlassCard(
      borderRadius: 18,
      enableBlur: false,
      fillColor: stripFill,
      border: Border.all(
        color: scheme.error.withValues(alpha: 0.42),
        width: 1.2,
      ),
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ExcludeSemantics(
                child: Icon(
                  Icons.emergency_outlined,
                  size: 18,
                  color: scheme.error,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    title,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: scheme.error,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          LayoutBuilder(
            builder: (context, constraints) {
              final useTwoColumns =
                  constraints.maxWidth >= 260 &&
                  MediaQuery.textScalerOf(context).scale(14) < 22;

              if (!useTwoColumns) {
                return Column(
                  children: [
                    for (var i = 0; i < links.length; i++) ...[
                      if (i > 0) const SizedBox(height: 8),
                      _CompactEmergencyTile(
                        title: links[i].title(l10n),
                        subtitle: links[i].subtitle(l10n),
                        onTap: () => onTap(links[i]),
                      ),
                    ],
                  ],
                );
              }

              final rows = <List<PortalLink>>[
                for (var i = 0; i < links.length; i += 2)
                  links.sublist(i, (i + 2).clamp(0, links.length)),
              ];

              return Column(
                children: [
                  for (var r = 0; r < rows.length; r++) ...[
                    if (r > 0) const SizedBox(height: 8),
                    IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (var i = 0; i < 2; i++) ...[
                            if (i > 0) const SizedBox(width: 8),
                            Expanded(
                              child: i < rows[r].length
                                  ? _CompactEmergencyTile(
                                      title: rows[r][i].title(l10n),
                                      subtitle: rows[r][i].subtitle(l10n),
                                      onTap: () => onTap(rows[r][i]),
                                    )
                                  : const SizedBox.shrink(),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _CompactEmergencyTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _CompactEmergencyTile({
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return GlassCard(
      onTap: onTap,
      haptic: true,
      borderRadius: 12,
      enableBlur: false,
      showShadow: false,
      fillColor: isDark ? UniMapColors.surfaceDarkCard : Colors.white,
      border: Border.all(
        color: scheme.error.withValues(alpha: 0.25),
        width: 1.0,
      ),
      padding: EdgeInsets.zero,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        height: 1.2,
                        color: scheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        height: 1.2,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: scheme.error,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Icon(
                  Icons.call_rounded,
                  size: 14,
                  color: scheme.onError,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
