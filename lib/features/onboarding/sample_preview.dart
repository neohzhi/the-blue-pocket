import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:the_blue_pocket/core/theme/uni_map_accents.dart';
import 'package:the_blue_pocket/core/widgets/glass/glass_card.dart';
import 'package:the_blue_pocket/core/widgets/grouped_rows.dart';
import 'package:the_blue_pocket/features/settings/widgets/nav_row.dart';
import 'package:the_blue_pocket/l10n/l10n.dart';

/// Frames a small, static illustration of a real screen. It adds the "SAMPLE"
/// tag (on the trailing edge, so it follows right-to-left languages), gives
/// screen readers one short [semanticLabel] instead of the contents, keeps the
/// contents from taking taps or focus, and caps text scaling inside the frame
/// only: the slide's own copy still follows the system setting.
class SamplePreview extends ConsumerWidget {
  final String semanticLabel;
  final Widget child;

  const SamplePreview({
    super.key,
    required this.semanticLabel,
    required this.child,
  });

  static const double maxWidth = 340;
  static const double maxTextScale = 1.2;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: maxWidth),
        child: Semantics(
          container: true,
          label: semanticLabel,
          child: ExcludeSemantics(
            child: ExcludeFocus(
              child: IgnorePointer(
                child: MediaQuery.withClampedTextScaling(
                  maxScaleFactor: maxTextScale,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: child,
                      ),
                      PositionedDirectional(
                        top: 0,
                        end: 14,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: scheme.primaryContainer,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            l10n.intro_sample_tag,
                            maxLines: 1,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.8,
                              color: scheme.onPrimaryContainer,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Sample of the Map and Student Hub entry points: the map's search pill above
/// two rows styled like the Settings list. Uses the app's own card, row and
/// accent widgets and its existing tab and search-hint strings.
class CampusSample extends ConsumerWidget {
  const CampusSample({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        GlassCard(
          borderRadius: 24,
          enableBlur: false,
          showShadow: false,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              Icon(Icons.search_rounded, color: scheme.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  l10n.map_search_hint,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        GroupedCard(
          child: Column(
            children: [
              NavRow(
                icon: Icons.map_outlined,
                iconColor: UniMapAccents.teal,
                label: l10n.nav_map,
                onTap: () {},
              ),
              const RowDivider(),
              NavRow(
                icon: Icons.school_outlined,
                iconColor: UniMapAccents.pink,
                label: l10n.nav_hub,
                onTap: () {},
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Combined sample of bus times and My Timetable used by the trimmed intro.
class TransitAndTimetableSample extends ConsumerWidget {
  const TransitAndTimetableSample({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        GlassCard(
          borderRadius: 18,
          enableBlur: false,
          showShadow: false,
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Icon(Icons.directions_bus_rounded, color: scheme.primary),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      l10n.nav_transit,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: scheme.onSurface,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              _SampleStop(
                label: l10n.intro_sample_stop('1'),
                isFirst: true,
                isLast: false,
              ),
              _SampleStop(
                label: l10n.intro_sample_stop('2'),
                isFirst: false,
                isLast: true,
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        GlassCard(
          borderRadius: 18,
          enableBlur: false,
          showShadow: false,
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Icon(Icons.calendar_month_rounded, color: scheme.primary),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      l10n.timetable_title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: scheme.onSurface,
                      ),
                    ),
                  ),
                  Icon(
                    Icons.notifications_active_outlined,
                    size: 18,
                    color: scheme.primary,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              _SampleClassRow(
                label: l10n.timetable_kind_lecture,
                accent: UniMapAccents.blue,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Sample of a bus route: a heading and three invented stops joined by a line.
/// Shows no times, so there are no formatted values to get wrong.
class TransitSample extends ConsumerWidget {
  const TransitSample({super.key});

  static const int stopCount = 3;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;

    return GlassCard(
      borderRadius: 20,
      enableBlur: false,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(Icons.directions_bus_rounded, color: scheme.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  l10n.nav_transit,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: scheme.onSurface,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < stopCount; i++)
            _SampleStop(
              label: l10n.intro_sample_stop('${i + 1}'),
              isFirst: i == 0,
              isLast: i == stopCount - 1,
            ),
        ],
      ),
    );
  }
}

class _SampleStop extends StatelessWidget {
  final String label;
  final bool isFirst;
  final bool isLast;

  const _SampleStop({
    required this.label,
    required this.isFirst,
    required this.isLast,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return SizedBox(
      height: 36,
      child: Row(
        children: [
          SizedBox(
            width: 14,
            child: Column(
              children: [
                Expanded(
                  child: Container(
                    width: 2,
                    color: isFirst ? Colors.transparent : scheme.outline,
                  ),
                ),
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: scheme.primary,
                    shape: BoxShape.circle,
                  ),
                ),
                Expanded(
                  child: Container(
                    width: 2,
                    color: isLast ? Colors.transparent : scheme.outline,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: scheme.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Sample of My Timetable: a heading with a reminder icon and two kind-labelled
/// class rows. Shows no times or subjects, so nothing depends on locale formats.
class TimetableSample extends ConsumerWidget {
  const TimetableSample({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;

    return GlassCard(
      borderRadius: 20,
      enableBlur: false,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(Icons.calendar_month_rounded, color: scheme.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  l10n.timetable_title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: scheme.onSurface,
                  ),
                ),
              ),
              Icon(
                Icons.notifications_active_outlined,
                size: 20,
                color: scheme.primary,
              ),
            ],
          ),
          const SizedBox(height: 12),
          _SampleClassRow(
            label: l10n.timetable_kind_lecture,
            accent: UniMapAccents.blue,
          ),
          const SizedBox(height: 8),
          _SampleClassRow(
            label: l10n.timetable_kind_lab,
            accent: UniMapAccents.violet,
          ),
        ],
      ),
    );
  }
}

class _SampleClassRow extends StatelessWidget {
  final String label;
  final Color accent;

  const _SampleClassRow({required this.label, required this.accent});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final badgeColor = accessibleAccent(accent, scheme.surface);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: badgeColor.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
        border: BorderDirectional(
          start: BorderSide(color: badgeColor, width: 3),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: scheme.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
