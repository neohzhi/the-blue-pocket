import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:the_blue_pocket/core/theme/uni_map_accents.dart';
import 'package:the_blue_pocket/core/widgets/grouped_rows.dart';
import 'package:the_blue_pocket/l10n/l10n.dart';
import 'package:the_blue_pocket/shared/campus/poi_category.dart';
import 'package:the_blue_pocket/shared/campus/poi_filter_provider.dart';

class CategoryFilterList extends StatelessWidget {
  const CategoryFilterList({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (int i = 0; i < PoiCategory.values.length; i++) ...[
          _CategoryRow(category: PoiCategory.values[i], index: i),
          if (i != PoiCategory.values.length - 1) const RowDivider(),
        ],
      ],
    );
  }
}

class _CategoryRow extends ConsumerWidget {
  final PoiCategory category;
  final int index;

  static const List<Color> _vibrantColors = [
    UniMapAccents.blue,
    UniMapAccents.green,
    UniMapAccents.gold,
    UniMapAccents.violet,
    UniMapAccents.red,
  ];

  const _CategoryRow({required this.category, required this.index});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final l10n = context.l10n;
    final categoryLabel = category.localizedLabel(l10n);
    final iconColor = _vibrantColors[index % _vibrantColors.length];

    final isVisible = ref.watch(
      poiFilterProvider.select((map) => map[category] ?? true),
    );

    return MergeSemantics(
      child: Semantics(
        toggled: isVisible,
        label: categoryLabel,
        onTap: () => ref.read(poiFilterProvider.notifier).toggle(category),
        child: InkWell(
          onTap: () => ref.read(poiFilterProvider.notifier).toggle(category),
          excludeFromSemantics: true,
          child: Container(
            constraints: const BoxConstraints(minHeight: kSettingsRowHeight),
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                RowIconBadge(icon: category.icon, color: iconColor),
                const SizedBox(width: 16),
                Expanded(
                  child: ExcludeSemantics(
                    child: Text(
                      categoryLabel,
                      style: TextStyle(
                        fontWeight: FontWeight.w500,
                        fontSize: 15.5,
                        color: scheme.onSurface,
                      ),
                    ),
                  ),
                ),
                ExcludeSemantics(
                  child: Switch(
                    value: isVisible,
                    onChanged: (value) => ref
                        .read(poiFilterProvider.notifier)
                        .setVisible(category, value),
                    activeThumbColor: scheme.primary,
                    activeTrackColor: scheme.primary.withValues(alpha: 0.3),
                    inactiveThumbColor: scheme.outline,
                    inactiveTrackColor: scheme.outlineVariant.withValues(
                      alpha: 0.4,
                    ),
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
