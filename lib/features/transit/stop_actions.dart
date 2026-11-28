import 'package:material_ui/material_ui.dart';

import 'package:the_blue_pocket/core/utils/text_scale.dart';
import 'package:the_blue_pocket/core/widgets/glass/glass_card.dart';
import 'package:the_blue_pocket/core/widgets/glass/glass_overlays.dart';
import 'package:the_blue_pocket/l10n/locale_provider.dart';
import 'package:the_blue_pocket/shared/campus/campus_data.dart';

Future<PoiLookupResult?> pickStopDestination(
  BuildContext context,
  Translate t,
  String stopName,
  List<PoiLookupResult> options,
) {
  return showGlassModalBottomSheet<PoiLookupResult>(
    context: context,
    maxHeightRatio: 0.6,
    builder: (ctx) {
      final scheme = Theme.of(ctx).colorScheme;

      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 2),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                t('transit_stop_pick_destination_title'),
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: scheme.onSurface,
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                t('transit_stop_pick_destination_body', {'stop': stopName}),
                style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
              ),
            ),
          ),
          Flexible(
            child: ListView.builder(
              shrinkWrap: true,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              itemCount: options.length,
              itemBuilder: (context, index) {
                final option = options[index];

                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: GlassCard(
                    borderRadius: 14,
                    enableBlur: false,
                    padding: EdgeInsets.zero,
                    fillColor: Colors.transparent,
                    showShadow: false,
                    onTap: () => Navigator.pop(ctx, option),
                    child: ListTile(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      leading: Icon(
                        Icons.pin_drop_rounded,
                        color: scheme.primary,
                      ),
                      title: Text(
                        t(option.poi.labelKey),
                        style: TextStyle(
                          fontWeight: FontWeight.w500,
                          color: scheme.onSurface,
                        ),
                      ),
                      trailing: Icon(
                        Icons.chevron_right_rounded,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 12),
        ],
      );
    },
  );
}

Future<bool?> confirmViewStopOnMap(
  BuildContext context,
  Translate t,
  String stopName,
) {
  return showGlassDialog<bool>(
    context: context,
    builder: (ctx) {
      final scheme = Theme.of(ctx).colorScheme;

      return Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: scheme.primary.withValues(alpha: 0.16),
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    Icons.pin_drop_rounded,
                    color: scheme.primary,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    t('transit_stop_map_confirm_title'),
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: scheme.onSurface,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              t('transit_stop_map_confirm_body', {'stop': stopName}),
              style: TextStyle(
                fontSize: 14,
                height: 1.4,
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 20),
            _DialogActions(
              cancelLabel: t('action_cancel'),
              confirmLabel: t('transit_stop_map_confirm_action'),
              cancel: OutlinedButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                style: OutlinedButton.styleFrom(
                  foregroundColor: scheme.onSurfaceVariant,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  side: BorderSide(color: scheme.outlineVariant),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: Text(t('action_cancel')),
              ),
              confirm: FilledButton(
                onPressed: () => Navigator.of(ctx).pop(true),
                style: FilledButton.styleFrom(
                  backgroundColor: scheme.primary,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: Text(t('transit_stop_map_confirm_action')),
              ),
            ),
          ],
        ),
      );
    },
  );
}

/// Cancel and confirm side by side when both labels fit on one line in their
/// half of the row; otherwise stacked, confirm first.
class _DialogActions extends StatelessWidget {
  final Widget cancel;
  final Widget confirm;
  final String cancelLabel;
  final String confirmLabel;

  const _DialogActions({
    required this.cancel,
    required this.confirm,
    required this.cancelLabel,
    required this.confirmLabel,
  });

  static const double _gap = 12;

  // The buttons use 0 horizontal padding, so this is the breathing room kept
  // around the label rather than the button's own padding.
  static const double _labelChrome = 24;

  static const TextStyle _labelStyle = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w600,
  );

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final slotWidth = (constraints.maxWidth - _gap) / 2;

        final sideBySide = allProbesFit(context, [
          FitProbe(cancelLabel, _labelStyle, chrome: _labelChrome),
          FitProbe(confirmLabel, _labelStyle, chrome: _labelChrome),
        ], slotWidth);

        if (!sideBySide) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [confirm, const SizedBox(height: 8), cancel],
          );
        }

        return Row(
          children: [
            Expanded(child: cancel),
            const SizedBox(width: _gap),
            Expanded(child: confirm),
          ],
        );
      },
    );
  }
}

void showStopMessage(BuildContext context, String message) {
  final scheme = Theme.of(context).colorScheme;

  ScaffoldMessenger.of(context)
    ..clearSnackBars()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: scheme.inverseSurface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        duration: const Duration(seconds: 4),
        content: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Icon(
              Icons.info_outline_rounded,
              size: 18,
              color: scheme.onInverseSurface,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: TextStyle(color: scheme.onInverseSurface, fontSize: 14),
              ),
            ),
          ],
        ),
      ),
    );
}
