import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'package:the_blue_pocket/core/theme/uni_map_colors.dart';
import 'package:the_blue_pocket/core/widgets/glass/glass_card.dart';
import 'package:the_blue_pocket/core/widgets/glass/glass_shadows.dart';

/// Shows a glass modal bottom sheet. The card extends to the bottom of the
/// screen, so content is wrapped in `SafeArea(top: false)` here; callers must
/// not add their own.
/// [onHeightChanged] reports the whole card's rendered height (e.g. to keep a
/// map pin clear of the sheet). [onDismissStart] fires once, the moment the
/// sheet starts leaving (barrier tap, back, or a drag released past the
/// threshold), not when its exit animation has finished, so things behind it
/// can move together with it.
Future<T?> showGlassModalBottomSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool isScrollControlled = true,
  double maxHeightRatio = 0.85,
  ValueChanged<double>? onHeightChanged,
  VoidCallback? onDismissStart,
  Color? barrierColor,
  AnimationStyle? sheetAnimationStyle,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: isScrollControlled,
    backgroundColor: Colors.transparent,
    barrierColor: barrierColor ?? Colors.black.withValues(alpha: 0.45),
    sheetAnimationStyle: sheetAnimationStyle,
    builder: (ctx) {
      final isDark = Theme.of(ctx).brightness == Brightness.dark;
      final maxHeight = MediaQuery.sizeOf(ctx).height * maxHeightRatio;
      final card = ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: Container(
          margin: const EdgeInsets.fromLTRB(10, 0, 10, 10),
          decoration: BoxDecoration(
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(28),
              bottom: Radius.circular(28),
            ),
            boxShadow: glassDiffuseShadows(ctx, opacityMultiplier: 1.5),
          ),
          child: ClipRRect(
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(28),
              bottom: Radius.circular(28),
            ),
            child: Container(
              decoration: BoxDecoration(
                color: isDark
                    ? UniMapColors.surfaceDarkCard.withValues(alpha: 0.94)
                    : Colors.white.withValues(alpha: 0.94),
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(28),
                  bottom: Radius.circular(28),
                ),
                border: Border.all(
                  color: isDark
                      ? Colors.white.withValues(alpha: 0.15)
                      : Colors.white.withValues(alpha: 0.60),
                  width: 1.2,
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(height: 10),
                  Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.25)
                          : Colors.black.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Flexible(child: SafeArea(top: false, child: builder(ctx))),
                ],
              ),
            ),
          ),
        ),
      );

      Widget result = card;
      if (onHeightChanged != null) {
        result = SizeReporter(
          onSizeChanged: (size) => onHeightChanged(size.height),
          child: result,
        );
      }
      if (onDismissStart != null) {
        result = _DismissStartListener(
          onDismissStart: onDismissStart,
          child: result,
        );
      }
      return result;
    },
  );
}

/// Calls [onDismissStart] once when the enclosing route's animation starts
/// running in reverse.
class _DismissStartListener extends StatefulWidget {
  final VoidCallback onDismissStart;
  final Widget child;

  const _DismissStartListener({
    required this.onDismissStart,
    required this.child,
  });

  @override
  State<_DismissStartListener> createState() => _DismissStartListenerState();
}

class _DismissStartListenerState extends State<_DismissStartListener> {
  Animation<double>? _animation;
  bool _fired = false;

  void _onStatus(AnimationStatus status) {
    if (_fired || status != AnimationStatus.reverse) return;
    _fired = true;
    widget.onDismissStart();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final animation = ModalRoute.of(context)?.animation;
    if (animation == _animation) return;
    _animation?.removeStatusListener(_onStatus);
    _animation = animation;
    _animation?.addStatusListener(_onStatus);
  }

  @override
  void dispose() {
    _animation?.removeStatusListener(_onStatus);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

Future<T?> showGlassDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool barrierDismissible = true,
}) {
  return showAdaptiveDialog<T>(
    context: context,
    barrierDismissible: barrierDismissible,
    barrierColor: Colors.black.withValues(alpha: 0.45),
    builder: (ctx) {
      return Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        child: GlassCard(
          borderRadius: 24,
          enableBlur: false,
          padding: EdgeInsets.zero,
          child: builder(ctx),
        ),
      );
    },
  );
}

/// Glass confirmation dialog with a cancel and a confirm button; true means
/// confirmed.
Future<bool> showGlassConfirmDialog(
  BuildContext context, {
  required String title,
  required String body,
  required String confirmLabel,
  required String cancelLabel,
  bool destructive = false,
}) async => (await _showConfirm(
  context,
  title: title,
  body: body,
  confirmLabel: confirmLabel,
  cancelLabel: cancelLabel,
  destructive: destructive,
)).confirmed;

/// [showGlassConfirmDialog] with a checkbox above the buttons. [toggled] is
/// the checkbox's state when the dialog closed, and false if it was dismissed.
Future<({bool confirmed, bool toggled})> showGlassConfirmDialogWithToggle(
  BuildContext context, {
  required String title,
  String? body,
  required String confirmLabel,
  required String cancelLabel,
  required String toggleLabel,
  bool toggleInitial = true,
  bool destructive = false,
}) => _showConfirm(
  context,
  title: title,
  body: body,
  confirmLabel: confirmLabel,
  cancelLabel: cancelLabel,
  destructive: destructive,
  toggleLabel: toggleLabel,
  toggleInitial: toggleInitial,
);

Future<({bool confirmed, bool toggled})> _showConfirm(
  BuildContext context, {
  required String title,
  String? body,
  required String confirmLabel,
  required String cancelLabel,
  required bool destructive,
  String? toggleLabel,
  bool toggleInitial = false,
}) async {
  // Held here, not in the builder, which runs again on rotation or font-size
  // changes and would reset the checkbox.
  final toggled = ValueNotifier<bool>(toggleInitial);
  final platform = Theme.of(context).platform;
  final isCupertino =
      platform == TargetPlatform.iOS || platform == TargetPlatform.macOS;
  final result = isCupertino
      ? await showAdaptiveDialog<({bool confirmed, bool toggled})>(
          context: context,
          barrierDismissible: true,
          builder: (ctx) => CupertinoAlertDialog(
            title: Text(title),
            content: (body == null && toggleLabel == null)
                ? null
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (body != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(body),
                        ),
                      if (toggleLabel != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Material(
                            type: MaterialType.transparency,
                            child: ValueListenableBuilder<bool>(
                              valueListenable: toggled,
                              builder: (_, value, _) =>
                                  CheckboxListTile.adaptive(
                                    contentPadding: EdgeInsets.zero,
                                    controlAffinity:
                                        ListTileControlAffinity.leading,
                                    value: value,
                                    onChanged: (v) =>
                                        toggled.value = v ?? false,
                                    title: Text(toggleLabel),
                                  ),
                            ),
                          ),
                        ),
                    ],
                  ),
            actions: [
              CupertinoDialogAction(
                onPressed: () =>
                    Navigator.of(ctx).pop((confirmed: false, toggled: false)),
                child: Text(cancelLabel),
              ),
              CupertinoDialogAction(
                isDestructiveAction: destructive,
                isDefaultAction: !destructive,
                onPressed: () =>
                    Navigator.of(ctx)
                        .pop((confirmed: true, toggled: toggled.value)),
                child: Text(confirmLabel),
              ),
            ],
          ),
        )
      : await showGlassDialog<({bool confirmed, bool toggled})>(
          context: context,
          builder: (ctx) {
            final theme = Theme.of(ctx);
            final scheme = theme.colorScheme;
            final buttonShape = RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            );
            return SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    header: true,
                    child: Text(title, style: theme.textTheme.titleLarge),
                  ),
                  if (body != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      body,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                  if (toggleLabel != null) ...[
                    const SizedBox(height: 8),
                    ValueListenableBuilder<bool>(
                      valueListenable: toggled,
                      builder: (_, value, _) => CheckboxListTile.adaptive(
                        contentPadding: EdgeInsets.zero,
                        controlAffinity: ListTileControlAffinity.leading,
                        value: value,
                        onChanged: (v) => toggled.value = v ?? false,
                        title: Text(toggleLabel),
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                  OverflowBar(
                    alignment: MainAxisAlignment.end,
                    spacing: 12,
                    overflowSpacing: 8,
                    children: [
                      OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(48, 48),
                          foregroundColor: scheme.onSurface,
                          side: BorderSide(color: scheme.outline),
                          shape: buttonShape,
                        ),
                        onPressed: () =>
                            Navigator.of(ctx)
                                .pop((confirmed: false, toggled: false)),
                        child: Text(cancelLabel),
                      ),
                      FilledButton(
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(48, 48),
                          backgroundColor: destructive ? scheme.error : null,
                          foregroundColor: destructive ? scheme.onError : null,
                          shape: buttonShape,
                        ),
                        onPressed: () =>
                            Navigator.of(ctx)
                                .pop((confirmed: true, toggled: toggled.value)),
                        child: Text(confirmLabel),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
  toggled.dispose();
  return result ?? (confirmed: false, toggled: false);
}
