import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:the_blue_pocket/l10n/locale_provider.dart';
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

/// Shows e.g. "250 m away · ~3 min walk" from the last known position, or the
/// category name when none is available. Never prompts for permission or starts
/// a location fix.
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
    final t = ref.watch(translationProvider);
    final scheme = Theme.of(context).colorScheme;

    final bool hasHours =
        poi.operatingHours != null && poi.operatingHours!.isNotEmpty;

    final String hoursText = hasHours
        ? poi.operatingHours!
              .map((hours) {
                if (hours.endDayKey != null) {
                  return '${t(hours.startDayKey)} - '
                      '${t(hours.endDayKey!)}\n'
                      '${hours.timeString}';
                }

                return '${t(hours.startDayKey)}\n'
                    '${hours.timeString}';
              })
              .join('\n')
        : '';

    final String descText =
        poi.description != null && poi.description!.isNotEmpty
        ? poi.description!.map((key) => t(key)).join(' • ')
        : '';

    final bool hasInfo = descText.isNotEmpty;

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
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 20),
                  height: 120,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: scheme.primaryContainer.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Stack(
                    children: [
                      if (poi.imageAsset != null)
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
                                      size: 48,
                                      color: scheme.primary.withValues(
                                        alpha: 0.7,
                                      ),
                                    ),
                                  ),
                            ),
                          ),
                        )
                      else
                        Center(
                          child: Icon(
                            _getIcon(poi),
                            size: 48,
                            color: scheme.primary.withValues(alpha: 0.7),
                          ),
                        ),
                      Positioned(
                        top: 12,
                        right: 12,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: scheme.surface.withValues(alpha: 0.9),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                _getIcon(poi),
                                size: 14,
                                color: scheme.primary,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                t(poi.category.labelKey).toUpperCase(),
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: scheme.primary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        t(poi.labelKey),
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: scheme.onSurface,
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
                                      child: Text(
                                        hoursText,
                                        style: TextStyle(
                                          fontSize: 13,
                                          height: 1.35,
                                          fontWeight: FontWeight.w500,
                                          color: scheme.onSurface,
                                        ),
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
                                      child: Text(
                                        descText,
                                        style: TextStyle(
                                          fontSize: 13,
                                          height: 1.35,
                                          color: scheme.onSurfaceVariant,
                                        ),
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
                    t('map_dialog_open_in_maps'),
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
