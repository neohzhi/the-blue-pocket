import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:the_blue_pocket/core/theme/accent_text.dart';
import 'package:the_blue_pocket/core/widgets/glass/glass_card.dart';
import 'package:the_blue_pocket/features/map/providers/map_view_mode_provider.dart';
import 'package:the_blue_pocket/l10n/locale_provider.dart';

/// Two-way switch between the flat 2D map and the tilted 3D map.
///
/// Looks and behaves like [ThemeSelector]. The visible labels are the short,
/// language-neutral "2D" and "3D"; each segment's tooltip, which screen
/// readers also announce, says in words what it does.
class MapViewSelector extends ConsumerWidget {
  const MapViewSelector({super.key});

  static const TextStyle _labelStyle = TextStyle(
    fontSize: 13.5,
    fontWeight: FontWeight.w600,
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationProvider);
    final scheme = Theme.of(context).colorScheme;
    final selected = ref.watch(mapViewModeProvider);

    final options = [
      (
        MapViewMode.flat,
        Icons.map_outlined,
        t('settings_map_view_2d'),
        t('settings_map_view_2d_desc'),
      ),
      (
        MapViewMode.tilted,
        Icons.layers_outlined,
        t('settings_map_view_3d'),
        t('settings_map_view_3d_desc'),
      ),
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: GlassCard(
        borderRadius: 18,
        enableBlur: false,
        padding: const EdgeInsets.all(4),
        child: SizedBox(
          width: double.infinity,
          child: SegmentedButton<MapViewMode>(
            segments: [
              for (final (mode, icon, label, description) in options)
                ButtonSegment<MapViewMode>(
                  value: mode,
                  icon: Icon(icon, size: 16),
                  label: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _labelStyle,
                  ),
                  tooltip: description,
                ),
            ],
            selected: {selected},
            onSelectionChanged: (selection) =>
                ref.read(mapViewModeProvider.notifier).setMode(selection.first),
            showSelectedIcon: false,
            style: SegmentedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 4),
              side: BorderSide.none,
              backgroundColor: Colors.transparent,
              selectedBackgroundColor: scheme.primary.withValues(alpha: 0.20),
              selectedForegroundColor: scheme.primaryText,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
