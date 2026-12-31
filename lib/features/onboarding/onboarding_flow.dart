import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:the_blue_pocket/core/utils/text_scale.dart';
import 'package:the_blue_pocket/core/widgets/glass/glass_scaffold.dart';
import 'package:the_blue_pocket/features/consent/launch_stage.dart';
import 'package:the_blue_pocket/features/onboarding/intro_slides.dart';
import 'package:the_blue_pocket/features/onboarding/language_step.dart';
import 'package:the_blue_pocket/features/onboarding/legal_step.dart';
import 'package:the_blue_pocket/features/onboarding/providers/intro_seen_provider.dart';
import 'package:the_blue_pocket/features/onboarding/providers/language_confirmed_provider.dart';
import 'package:the_blue_pocket/l10n/app_language.dart';
import 'package:the_blue_pocket/l10n/l10n.dart';
import 'package:the_blue_pocket/l10n/locale_provider.dart';

enum _Step { language, intro, legal }

/// First-run flow: language, a short intro, then the legal terms with the
/// consent checkbox. Shown instead of the app until the current terms are
/// accepted, so nothing behind it (map, location) starts before consent.
///
/// [startAt] comes from `resolveLaunchStage`. Someone who only needs to accept
/// updated terms (`LaunchStage.reconsent`) sees just the consent screen with a
/// short notice, with no Back or progress, because they have been through the
/// rest before.
class OnboardingFlow extends ConsumerStatefulWidget {
  final LaunchStage startAt;

  const OnboardingFlow({super.key, required this.startAt});

  @override
  ConsumerState<OnboardingFlow> createState() => _OnboardingFlowState();
}

class _OnboardingFlowState extends ConsumerState<OnboardingFlow> {
  late _Step _step;
  late final bool _reconsent;

  /// Set when the person comes back from the consent step, so the intro opens
  /// on its last slide instead of the first.
  bool _introAtEnd = false;

  final GlobalKey<IntroSlidesState> _introKey = GlobalKey<IntroSlidesState>();

  @override
  void initState() {
    super.initState();
    _reconsent = widget.startAt == LaunchStage.reconsent;
    _step = switch (widget.startAt) {
      LaunchStage.language => _Step.language,
      LaunchStage.intro => _Step.intro,
      LaunchStage.consent ||
      LaunchStage.reconsent ||
      LaunchStage.app => _Step.legal,
    };

    if (widget.startAt == LaunchStage.language) {
      // Preselect the phone's language (English if we don't support it).
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final guess = AppLanguage.fromLocales(
          WidgetsBinding.instance.platformDispatcher.locales,
        );
        ref.read(localeProvider.notifier).setLanguage(guess);
      });
    }
  }

  void _goTo(_Step step) => setState(() => _step = step);

  void _continueFromLanguage() {
    unawaited(ref.read(languageConfirmedProvider.notifier).confirm());
    _introAtEnd = false;
    _goTo(_Step.intro);
  }

  void _finishIntro() {
    unawaited(ref.read(introSeenProvider.notifier).markSeen());
    _goTo(_Step.legal);
  }

  void _backToIntro() {
    _introAtEnd = true;
    _goTo(_Step.intro);
  }

  @override
  Widget build(BuildContext context) {
    final onLegal = _step == _Step.legal;

    return PopScope(
      // Language: system back leaves the app. Intro: the slides handle back
      // themselves (their own PopScope blocks the pop). Consent: back returns
      // to the intro, except when only re-consent is asked for, where there is
      // nothing earlier and back leaves the app.
      canPop: !onLegal || _reconsent,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && onLegal) _backToIntro();
      },
      child: GlassScaffold(
        body: SafeArea(
          child: Column(
            children: [
              if (!_reconsent)
                _TopBar(
                  step: _step.index,
                  total: _Step.values.length,
                  showProgress: _step != _Step.intro,
                  onBack: switch (_step) {
                    _Step.language => null,
                    _Step.intro => () {
                      final intro = _introKey.currentState;
                      if (intro != null) {
                        intro.handleBack();
                      } else {
                        _goTo(_Step.language);
                      }
                    },
                    _Step.legal => _backToIntro,
                  },
                ),
              Expanded(
                child: AnimatedSwitcher(
                  duration: prefersReducedMotion(context)
                      ? Duration.zero
                      : const Duration(milliseconds: 240),
                  child: switch (_step) {
                    _Step.language => LanguageStep(
                      key: const ValueKey(_Step.language),
                      onContinue: _continueFromLanguage,
                    ),
                    _Step.intro => IntroSlides(
                      key: _introKey,
                      initialPage: _introAtEnd ? IntroSlides.slideCount - 1 : 0,
                      onFinished: _finishIntro,
                      onSkip: _finishIntro,
                      onBackFromFirst: () => _goTo(_Step.language),
                    ),
                    _Step.legal => LegalStep(
                      key: const ValueKey(_Step.legal),
                      reconsent: _reconsent,
                    ),
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TopBar extends ConsumerWidget {
  final int step;
  final int total;
  final bool showProgress;
  final VoidCallback? onBack;

  const _TopBar({
    required this.step,
    required this.total,
    required this.showProgress,
    this.onBack,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final duration = prefersReducedMotion(context)
        ? Duration.zero
        : const Duration(milliseconds: 200);

    return SizedBox(
      height: 56,
      child: Row(
        children: [
          SizedBox(
            width: 56,
            child: onBack == null
                ? null
                : IconButton(
                    tooltip: MaterialLocalizations.of(context)
                        .backButtonTooltip,
                    onPressed: onBack,
                    icon: Icon(Icons.adaptive.arrow_back),
                  ),
          ),
          Expanded(
            // Dots show progress without words; the label is for screen readers.
            // The intro has its own page indicator, so this one steps aside.
            child: showProgress
                ? Semantics(
                    label: l10n.onboarding_step_of('${step + 1}', '$total'),
                    child: ExcludeSemantics(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          for (var i = 0; i < total; i++)
                            AnimatedContainer(
                              duration: duration,
                              margin: const EdgeInsets.symmetric(horizontal: 3),
                              height: 8,
                              width: i == step ? 24 : 8,
                              decoration: BoxDecoration(
                                color: i <= step
                                    ? scheme.primary
                                    : scheme.primary.withValues(alpha: 0.25),
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                        ],
                      ),
                    ),
                  )
                : const SizedBox.shrink(),
          ),
          const SizedBox(width: 56),
        ],
      ),
    );
  }
}
