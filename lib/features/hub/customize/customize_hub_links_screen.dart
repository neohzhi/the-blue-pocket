import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/semantics.dart' show SemanticsService;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:the_blue_pocket/core/theme/uni_map_colors.dart';
import 'package:the_blue_pocket/core/utils/text_scale.dart';
import 'package:the_blue_pocket/core/widgets/app_snack_bar.dart';
import 'package:the_blue_pocket/core/widgets/glass/glass_card.dart';
import 'package:the_blue_pocket/core/widgets/glass/glass_scaffold.dart';
import 'package:the_blue_pocket/core/widgets/grouped_rows.dart';
import 'package:the_blue_pocket/features/hub/hub_links.dart';
import 'package:the_blue_pocket/features/hub/providers/hub_layout_provider.dart';
import 'package:the_blue_pocket/l10n/l10n.dart';
import 'package:the_blue_pocket/l10n/locale_provider.dart';

const TextStyle _titleStyle = TextStyle(
  fontWeight: FontWeight.w500,
  fontSize: 15.5,
);

/// Horizontal padding of the list itself.
const double _listSidePadding = 16;

/// Width a row spends on everything except its title when the move buttons sit
/// beside the toggle: left padding 16, icon badge 36, gap 16, Switch 52, right
/// padding 8, two 48 dp move buttons 96, trailing gap 4, plus 8 of safety margin.
const double _besideChrome = 16 + 36 + 16 + 52 + 8 + 96 + 4 + 8;

/// Lets the user choose which Student Hub portals show, and their order.
///
/// Three ways to reorder, so nobody is left out: press and hold a row to drag it,
/// the move buttons on each row (also what switch and keyboard users reach), and the
/// reorder actions screen readers get from the list itself. Every move is announced
/// with the new position.
class CustomizeHubLinksScreen extends ConsumerWidget {
  const CustomizeHubLinksScreen({super.key});

  void _announce(BuildContext context, String message) {
    if (!MediaQuery.supportsAnnounceOf(context)) return;
    SemanticsService.sendAnnouncement(
      View.of(context),
      message,
      Directionality.of(context),
    );
  }

  Future<void> _move(
    BuildContext context,
    WidgetRef ref,
    List<PortalLink> ordered,
    int from,
    int to,
  ) async {
    final l10n = ref.read(l10nProvider);
    final link = ordered[from];
    unawaited(HapticFeedback.selectionClick());
    await ref.read(hubLayoutProvider.notifier).move(link.id, to);
    if (!context.mounted) return;
    _announce(
      context,
      l10n.hubcustom_moved_announcement(
        link.title(l10n),
        '${to + 1}',
        '${ordered.length}',
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationProvider);
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final layout = ref.watch(hubLayoutProvider);
    final ordered = layout.ordered(kAcademicLinks);
    final visibleCount = ordered.where((l) => !layout.isHidden(l)).length;
    final bottom = MediaQuery.of(context).padding.bottom + 30.0;

    return GlassScaffold(
      appBar: AppBar(title: Text(t('hubcustom_title')), centerTitle: true),
      body: SafeArea(
        bottom: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            // One layout for the whole list, so rows never differ from each other.
            // Beside the move buttons if EVERY title fits in two lines there (measured
            // with the user's text size and language), otherwise the buttons go under
            // the toggle on every row.
            final cardWidth = constraints.maxWidth - _listSidePadding * 2;
            final beside = ordered.every(
              (l) => textFitsLines(
                context,
                l.title(l10n),
                _titleStyle,
                cardWidth - _besideChrome,
                maxLines: 2,
              ),
            );

            return ReorderableListView.builder(
              padding: EdgeInsets.fromLTRB(
                _listSidePadding,
                8,
                _listSidePadding,
                bottom,
              ),
              itemCount: ordered.length,
              onReorderItem: (oldIndex, newIndex) {
                // newIndex is already the final position (the removed row accounted
                // for), so it can be used as is.
                if (newIndex != oldIndex) {
                  _move(context, ref, ordered, oldIndex, newIndex);
                }
              },
              header: Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
                child: Text(
                  t('hubcustom_intro'),
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.4,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
              footer: Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      t('hubcustom_tip'),
                      style: TextStyle(
                        fontSize: 12.5,
                        height: 1.35,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      t('hubcustom_min_one'),
                      style: TextStyle(
                        fontSize: 12.5,
                        height: 1.35,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextButton.icon(
                      style: TextButton.styleFrom(
                        minimumSize: const Size(48, 48),
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                      ),
                      onPressed: layout.isDefault
                          ? null
                          : () async {
                              final messenger = ScaffoldMessenger.of(context);
                              await ref
                                  .read(hubLayoutProvider.notifier)
                                  .reset();
                              if (!context.mounted) return;
                              final message = t('hubcustom_reset_snackbar');
                              showAppSnackBar(messenger, scheme, message);
                            },
                      icon: const Icon(Icons.restart_alt_rounded),
                      label: Text(t('hubcustom_reset')),
                    ),
                  ],
                ),
              ),
              itemBuilder: (context, index) {
                final link = ordered[index];
                final visible = !layout.isHidden(link);
                final title = link.title(l10n);

                return _LinkRow(
                  key: ValueKey(link.id),
                  icon: link.icon,
                  title: title,
                  visible: visible,
                  // The last visible portal can't be switched off.
                  canToggle: !(visible && visibleCount == 1),
                  lastVisibleHint: t('hubcustom_min_one'),
                  canMoveUp: index > 0,
                  canMoveDown: index < ordered.length - 1,
                  moveUpLabel: t('hubcustom_move_up', {'title': title}),
                  moveDownLabel: t('hubcustom_move_down', {'title': title}),
                  onToggle: () => ref
                      .read(hubLayoutProvider.notifier)
                      .setVisible(link.id, !visible),
                  onMoveUp: () =>
                      _move(context, ref, ordered, index, index - 1),
                  onMoveDown: () =>
                      _move(context, ref, ordered, index, index + 1),
                  stacked: !beside,
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class _LinkRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final bool visible;
  final bool canToggle;
  final String lastVisibleHint;
  final bool canMoveUp;
  final bool canMoveDown;
  final String moveUpLabel;
  final String moveDownLabel;
  final VoidCallback onToggle;
  final VoidCallback onMoveUp;
  final VoidCallback onMoveDown;

  /// True: move buttons on their own line under the toggle (set for the whole list).
  final bool stacked;

  const _LinkRow({
    super.key,
    required this.icon,
    required this.title,
    required this.visible,
    required this.canToggle,
    required this.lastVisibleHint,
    required this.canMoveUp,
    required this.canMoveDown,
    required this.moveUpLabel,
    required this.moveDownLabel,
    required this.onToggle,
    required this.onMoveUp,
    required this.onMoveDown,
    required this.stacked,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    // Same pattern as the app's other toggle rows (see CategoryFilterList): one
    // merged, labelled toggle for screen readers; text and Switch kept out of the tree.
    Widget toggleRegion() => MergeSemantics(
      child: Semantics(
        toggled: visible,
        enabled: canToggle,
        label: title,
        hint: canToggle ? null : lastVisibleHint,
        onTap: canToggle ? onToggle : null,
        child: InkWell(
          onTap: canToggle ? onToggle : null,
          excludeFromSemantics: true,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            constraints: const BoxConstraints(minHeight: kSettingsRowHeight),
            padding: const EdgeInsets.only(left: 16, right: 8),
            child: Row(
              children: [
                RowIconBadge(
                  icon: icon,
                  color: visible
                      ? UniMapColors.primaryBlue
                      : scheme.onSurfaceVariant,
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: ExcludeSemantics(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Text(
                        title,
                        style: _titleStyle.copyWith(
                          color: visible
                              ? scheme.onSurface
                              : scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                ),
                ExcludeSemantics(
                  child: Switch(
                    value: visible,
                    onChanged: canToggle ? (_) => onToggle() : null,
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

    // Two 48 dp targets, each its own labelled button ("Move URLearn up").
    final moveButtons = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          onPressed: canMoveUp ? onMoveUp : null,
          tooltip: moveUpLabel,
          icon: const Icon(Icons.arrow_upward_rounded),
        ),
        IconButton(
          onPressed: canMoveDown ? onMoveDown : null,
          tooltip: moveDownLabel,
          icon: const Icon(Icons.arrow_downward_rounded),
        ),
      ],
    );

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: GlassCard(
        borderRadius: 16,
        enableBlur: false,
        showShadow: false,
        padding: EdgeInsets.zero,
        child: stacked
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  toggleRegion(),
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: Padding(
                      padding: const EdgeInsetsDirectional.only(
                        end: 4,
                        bottom: 4,
                      ),
                      child: moveButtons,
                    ),
                  ),
                ],
              )
            : Row(
                children: [
                  Expanded(child: toggleRegion()),
                  moveButtons,
                  const SizedBox(width: 4),
                ],
              ),
      ),
    );
  }
}
