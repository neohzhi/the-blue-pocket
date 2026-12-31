import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:the_blue_pocket/core/theme/accent_text.dart';
import 'package:the_blue_pocket/l10n/l10n.dart';
import 'package:the_blue_pocket/shared/campus/poi_category.dart';
import 'package:the_blue_pocket/shared/campus/pois/poi_models.dart';

/// Width, in physical pixels, that POI photos are decoded at. Without it a
/// full-size photo is decoded when the sheet opens, which stalls the first
/// frames of the sheet animation.
int poiImageCacheWidth(BuildContext context) =>
    (MediaQuery.sizeOf(context).width * MediaQuery.devicePixelRatioOf(context))
        .round();

/// Decodes a POI's photo ahead of the sheet, off the UI thread. Safe to call
/// without awaiting; failures are ignored (the sheet has its own fallback).
Future<void> precachePoiImage(BuildContext context, PoiMarker poi) async {
  final asset = poi.imageAsset;
  if (asset == null) return;

  try {
    await precacheImage(
      ResizeImage(AssetImage(asset), width: poiImageCacheWidth(context)),
      context,
    );
  } catch (_) {}
}

/// Displays a POI's photo, category badge, name, operating hours, description,
/// and an action to open directions in an external maps app.
class PoiDetailSheet extends ConsumerWidget {
  final PoiMarker poi;
  final VoidCallback onOpenInMaps;

  const PoiDetailSheet({
    super.key,
    required this.poi,
    required this.onOpenInMaps,
  });

  IconData _getIcon(PoiMarker poi) => poi.flutterIcon ?? poi.category.icon;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;

    final bool hasHours =
        poi.operatingHours != null && poi.operatingHours!.isNotEmpty;

    final List<PoiAmenity> amenities = poi.description ?? const [];
    final bool hasInfo = amenities.isNotEmpty;

    final categoryBadge = Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: poi.imageAsset != null
            ? scheme.surface.withValues(alpha: 0.9)
            : scheme.primary.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(_getIcon(poi), size: 14, color: scheme.primary),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              poi.category.localizedLabel(l10n),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: scheme.primaryText,
              ),
            ),
          ),
        ],
      ),
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.only(top: 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (poi.imageAsset != null) ...[
                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 20),
                    height: 140,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: scheme.primaryContainer.withValues(alpha: 0.4),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Stack(
                      children: [
                        Positioned.fill(
                          child: ExcludeSemantics(
                            child: Image.asset(
                              poi.imageAsset!,
                              fit: BoxFit.cover,
                              cacheWidth: poiImageCacheWidth(context),
                              errorBuilder: (context, error, stackTrace) =>
                                  Center(
                                    child: Icon(
                                      _getIcon(poi),
                                      size: 40,
                                      color: scheme.primary.withValues(
                                        alpha: 0.6,
                                      ),
                                    ),
                                  ),
                            ),
                          ),
                        ),
                        PositionedDirectional(
                          top: 12,
                          start: 12,
                          end: 12,
                          child: Align(
                            alignment: AlignmentDirectional.topEnd,
                            child: categoryBadge,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (poi.imageAsset == null) ...[
                        categoryBadge,
                        const SizedBox(height: 10),
                      ],
                      Semantics(
                        header: true,
                        child: Text(
                          poi.localizedLabel(l10n),
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            color: scheme.onSurface,
                          ),
                        ),
                      ),
                      if (hasHours || hasInfo) ...[
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: scheme.surfaceContainerHighest.withValues(
                              alpha: 0.35,
                            ),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: scheme.outline.withValues(alpha: 0.1),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (hasHours) ...[
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Padding(
                                      padding: const EdgeInsets.only(top: 2),
                                      child: Icon(
                                        Icons.access_time_rounded,
                                        size: 16,
                                        color: scheme.primary,
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          for (
                                            var i = 0;
                                            i < poi.operatingHours!.length;
                                            i++
                                          ) ...[
                                            if (i > 0)
                                              const SizedBox(height: 6),
                                            Text(
                                              poi.operatingHours![i].endDay !=
                                                      null
                                                  ? '${poi.operatingHours![i].startDay.localizedLabel(l10n)} - ${poi.operatingHours![i].endDay!.localizedLabel(l10n)}'
                                                  : poi
                                                        .operatingHours![i]
                                                        .startDay
                                                        .localizedLabel(l10n),
                                              style: TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w600,
                                                color: scheme.onSurfaceVariant,
                                              ),
                                            ),
                                            Text(
                                              poi.operatingHours![i]
                                                  .formatTimeRange(context),
                                              style: TextStyle(
                                                fontSize: 13,
                                                height: 1.35,
                                                fontWeight: FontWeight.w500,
                                                color: scheme.onSurface,
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                if (hasInfo) const SizedBox(height: 10),
                              ],
                              if (hasInfo)
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Padding(
                                      padding: const EdgeInsets.only(top: 2),
                                      child: Icon(
                                        Icons.info_outline_rounded,
                                        size: 16,
                                        color: scheme.primary,
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Wrap(
                                        spacing: 6,
                                        runSpacing: 6,
                                        children: [
                                          for (final amenity in amenities)
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 8,
                                                    vertical: 3,
                                                  ),
                                              decoration: BoxDecoration(
                                                color: scheme.surface
                                                    .withValues(alpha: 0.85),
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                                border: Border.all(
                                                  color: scheme.outlineVariant
                                                      .withValues(alpha: 0.5),
                                                ),
                                              ),
                                              child: Text(
                                                amenity.localizedLabel(l10n),
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w500,
                                                  color:
                                                      scheme.onSurfaceVariant,
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
          child: Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: onOpenInMaps,
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  icon: const Icon(Icons.open_in_new_rounded),
                  label: Text(
                    l10n.map_dialog_open_in_maps,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
