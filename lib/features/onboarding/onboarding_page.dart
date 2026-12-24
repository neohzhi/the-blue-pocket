import 'package:material_ui/material_ui.dart';
import 'package:flutter/semantics.dart' show AttributedString;

import 'package:the_blue_pocket/core/theme/accent_text.dart';
import 'package:the_blue_pocket/core/widgets/grouped_rows.dart';

/// Layout shared by every onboarding step: a hero illustration and content that
/// scroll together, with the main action pinned below so it is always reachable,
/// at any font size. Capped in width for tablets.
class OnboardingPage extends StatelessWidget {
  final Widget hero;
  final List<Widget> children;
  final Widget action;

  const OnboardingPage({
    super.key,
    required this.hero,
    required this.children,
    required this.action,
  });

  static const double _maxWidth = 560;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(4, 8, 4, 16),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: _maxWidth),
                child: Column(
                  spacing: 12,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(child: hero),
                    const SizedBox(height: 12),
                    for (final child in children)
                      // GroupedCard already carries the 16dp side inset.
                      child is GroupedCard
                          ? child
                          : Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                              ),
                              child: child,
                            ),
                  ],
                ),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: _maxWidth),
              child: SizedBox(width: double.infinity, child: action),
            ),
          ),
        ),
      ],
    );
  }
}

/// The step's illustration: an icon badge, optionally ringed by small glyph chips.
/// Stands in for a title, so it carries the step's heading for screen readers
/// ([semanticLabel]) and is otherwise hidden from them.
class OnboardingHero extends StatelessWidget {
  final IconData icon;
  final AttributedString semanticLabel;

  /// Up to three short glyphs floated around the badge.
  final List<String> glyphs;

  const OnboardingHero({
    super.key,
    required this.icon,
    required this.semanticLabel,
    this.glyphs = const [],
  });

  static const _chipAlignments = [
    Alignment(-0.9, -0.75),
    Alignment(0.95, -0.35),
    Alignment(-0.55, 0.95),
  ];

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Semantics(
      header: true,
      attributedLabel: semanticLabel,
      child: ExcludeSemantics(
        child: SizedBox(
          width: 190,
          height: 132,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: 92,
                height: 92,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      scheme.primary,
                      scheme.primary.withValues(alpha: 0.72),
                    ],
                  ),
                ),
                child: Icon(icon, size: 46, color: scheme.onPrimary),
              ),
              for (
                var i = 0;
                i < glyphs.length && i < _chipAlignments.length;
                i++
              )
                Align(
                  alignment: _chipAlignments[i],
                  child: Container(
                    width: 38,
                    height: 38,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: scheme.surface,
                      border: Border.all(
                        color: scheme.primary.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Text(
                      glyphs[i],
                      textScaler: TextScaler.noScaling,
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: scheme.primaryText,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The pinned primary action of a step.
class OnboardingButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback? onPressed;
  final bool busy;

  const OnboardingButton({
    super.key,
    required this.label,
    required this.icon,
    required this.onPressed,
    this.busy = false,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(child: Text(label, textAlign: TextAlign.center)),
          const SizedBox(width: 10),
          busy
              ? SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: scheme.onPrimary,
                  ),
                )
              : Icon(icon, size: 20),
        ],
      ),
    );
  }
}
