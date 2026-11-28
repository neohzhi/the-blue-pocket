import 'package:material_ui/material_ui.dart';

import 'package:the_blue_pocket/features/hub/hub_links.dart';
import 'package:the_blue_pocket/features/hub/widgets/academic_grid_card.dart';
import 'package:the_blue_pocket/l10n/locale_provider.dart';

/// Responsive grid of portal cards. Each row sizes to its tallest card and
/// stretches siblings to match, so heights stay aligned yet grow with text
/// scaling and translations. A short last row keeps the same card width and stays
/// left-aligned.
class AcademicLinksGrid extends StatelessWidget {
  final List<PortalLink> links;
  final Translate t;
  final void Function(PortalLink link) onOpen;

  const AcademicLinksGrid({
    super.key,
    required this.links,
    required this.t,
    required this.onOpen,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final crossAxisCount = (constraints.maxWidth / 190).floor().clamp(2, 4);

        const spacing = 12.0;

        final rows = <List<PortalLink>>[
          for (var i = 0; i < links.length; i += crossAxisCount)
            links.sublist(i, (i + crossAxisCount).clamp(0, links.length)),
        ];

        return Column(
          children: [
            for (var r = 0; r < rows.length; r++) ...[
              if (r > 0) const SizedBox(height: spacing),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Every row has the same number of slots, so a short last row
                    // (an odd count) keeps its cards the same width, left-aligned,
                    // instead of stretching to fill the row.
                    for (var i = 0; i < crossAxisCount; i++) ...[
                      if (i > 0) const SizedBox(width: spacing),
                      Expanded(
                        child: i < rows[r].length
                            ? AcademicGridCard(
                                title: t(rows[r][i].titleKey),
                                subtitle: t(rows[r][i].subtitleKey),
                                icon: rows[r][i].icon,
                                onTap: () => onOpen(rows[r][i]),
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
    );
  }
}
