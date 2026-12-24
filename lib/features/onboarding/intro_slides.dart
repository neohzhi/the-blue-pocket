import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:the_blue_pocket/core/utils/text_scale.dart';
import 'package:the_blue_pocket/core/widgets/glass/glass_card.dart';
import 'package:the_blue_pocket/core/widgets/glass/glass_scaffold.dart';
import 'package:the_blue_pocket/features/consent/providers/consent_provider.dart';
import 'package:the_blue_pocket/features/onboarding/onboarding_page.dart';
import 'package:the_blue_pocket/features/onboarding/sample_preview.dart';
import 'package:the_blue_pocket/l10n/locale_provider.dart';

/// The short intro: what the app does, its signature workflows, then what it
/// does with data. Four swipeable slides with a page indicator, Skip and
/// Next / Get started (Done when replayed from Settings).
///
/// System Back steps to the previous slide; on the first slide it calls
/// [onBackFromFirst] (a no-op when null), so it never drops the person into the
/// app by itself.
class IntroSlides extends ConsumerStatefulWidget {
  /// Replayed from Settings: the last slide shows the consent state and the
  /// final button reads Done.
  final bool replay;
  final int initialPage;

  /// Last slide's button (Get started / Done).
  final VoidCallback onFinished;

  /// Skip: jump past the remaining slides.
  final VoidCallback onSkip;
  final VoidCallback? onBackFromFirst;

  const IntroSlides({
    super.key,
    required this.onFinished,
    required this.onSkip,
    this.onBackFromFirst,
    this.replay = false,
    this.initialPage = 0,
  });

  static const int slideCount = 4;

  @override
  ConsumerState<IntroSlides> createState() => _IntroSlidesState();
}

class _IntroSlidesState extends ConsumerState<IntroSlides> {
  late final PageController _controller;
  late int _page;

  @override
  void initState() {
    super.initState();
    const last = IntroSlides.slideCount - 1;
    _page = widget.initialPage < 0
        ? 0
        : (widget.initialPage > last ? last : widget.initialPage);
    _controller = PageController(initialPage: _page);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  bool get _isLast => _page == IntroSlides.slideCount - 1;

  Duration get _pageDuration => prefersReducedMotion(context)
      ? Duration.zero
      : const Duration(milliseconds: 280);

  void _next() {
    if (_isLast) {
      widget.onFinished();
      return;
    }
    _controller.nextPage(duration: _pageDuration, curve: Curves.easeOutCubic);
  }

  void _back() {
    if (_page > 0) {
      _controller.previousPage(
        duration: _pageDuration,
        curve: Curves.easeOutCubic,
      );
      return;
    }
    widget.onBackFromFirst?.call();
  }

  @override
  Widget build(BuildContext context) {
    final t = ref.watch(translationProvider);
    final consented = ref.watch(consentProvider) >= kTermsVersion;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: Column(
        children: [
          // Keeps its height on the last slide so the pager does not jump.
          SizedBox(
            height: 48,
            child: Align(
              alignment: AlignmentDirectional.centerEnd,
              child: _isLast
                  ? null
                  : Padding(
                      padding: const EdgeInsetsDirectional.only(end: 8),
                      child: TextButton(
                        style: TextButton.styleFrom(
                          minimumSize: const Size(48, 48),
                        ),
                        onPressed: widget.onSkip,
                        child: Text(t('intro_skip')),
                      ),
                    ),
            ),
          ),
          Expanded(
            child: PageView(
              controller: _controller,
              onPageChanged: (index) => setState(() => _page = index),
              children: [
                _Slide(
                  title: t('intro1_title'),
                  body: t('intro1_body'),
                  visual: SamplePreview(
                    semanticLabel: t('intro1_preview_label'),
                    child: const CampusSample(),
                  ),
                ),
                _Slide(
                  title: t('intro2_title'),
                  body: t('intro2_body'),
                  visual: SamplePreview(
                    semanticLabel: t('intro2_preview_label'),
                    child: const TransitSample(),
                  ),
                ),
                _Slide(
                  title: t('intro_timetable_title'),
                  body: t('intro_timetable_body'),
                  visual: SamplePreview(
                    semanticLabel: t('intro_timetable_preview_label'),
                    child: const TimetableSample(),
                  ),
                ),
                _Slide(
                  title: t('intro3_title'),
                  visual: const _PrivacyBadge(),
                  extra: [
                    for (final key in const [
                      'intro3_point1',
                      'intro3_point2',
                      'intro3_point3',
                      'intro3_point4',
                    ])
                      _Point(text: t(key)),
                    if (widget.replay)
                      _ConsentState(
                        text: t(
                          consented
                              ? 'intro3_consent_given'
                              : 'intro3_consent_pending',
                        ),
                        given: consented,
                      ),
                  ],
                ),
              ],
            ),
          ),
          _PageIndicator(page: _page, count: IntroSlides.slideCount),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: SizedBox(
                  width: double.infinity,
                  child: OnboardingButton(
                    label: _isLast
                        ? t(widget.replay ? 'intro_done' : 'intro_get_started')
                        : t('intro_next'),
                    icon: _isLast
                        ? Icons.check_rounded
                        : Icons.arrow_forward_rounded,
                    onPressed: _next,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A slide: visual, heading, optional paragraph and extra rows. Scrolls, so it
/// stays usable at large text sizes.
class _Slide extends StatelessWidget {
  final Widget visual;
  final String title;
  final String? body;
  final List<Widget> extra;

  const _Slide({
    required this.visual,
    required this.title,
    this.body,
    this.extra = const [],
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    // Centres the content in the space the pager gives it, and still scrolls
    // when the content is taller (large text, small phones).
    return LayoutBuilder(
      builder: (context, constraints) {
        const verticalPadding = 8.0 + 16.0;
        final minHeight = constraints.maxHeight > verticalPadding
            ? constraints.maxHeight - verticalPadding
            : 0.0;

        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: minHeight),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    visual,
                    const SizedBox(height: 24),
                    Semantics(
                      header: true,
                      child: Text(
                        title,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          color: scheme.onSurface,
                        ),
                      ),
                    ),
                    if (body != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        body!,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 15,
                          height: 1.45,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                    if (extra.isNotEmpty) const SizedBox(height: 16),
                    ...extra,
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _PrivacyBadge extends StatelessWidget {
  const _PrivacyBadge();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Center(
      child: ExcludeSemantics(
        child: Container(
          width: 88,
          height: 88,
          decoration: BoxDecoration(
            color: scheme.primaryContainer,
            shape: BoxShape.circle,
          ),
          child: Icon(
            Icons.privacy_tip_outlined,
            size: 44,
            color: scheme.onPrimaryContainer,
          ),
        ),
      ),
    );
  }
}

class _Point extends StatelessWidget {
  final String text;

  const _Point({required this.text});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ExcludeSemantics(
            child: Icon(
              Icons.check_circle_outline_rounded,
              size: 20,
              color: scheme.primary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 14,
                height: 1.4,
                color: scheme.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ConsentState extends StatelessWidget {
  final String text;
  final bool given;

  const _ConsentState({required this.text, required this.given});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return GlassCard(
      borderRadius: 16,
      enableBlur: false,
      showShadow: false,
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ExcludeSemantics(
            child: Icon(
              given ? Icons.verified_user_rounded : Icons.info_outline_rounded,
              size: 20,
              color: scheme.primary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 14,
                height: 1.4,
                color: scheme.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Dots that stretch for the current page. The label is for screen readers and
/// is announced when the page changes.
class _PageIndicator extends ConsumerWidget {
  final int page;
  final int count;

  const _PageIndicator({required this.page, required this.count});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationProvider);
    final scheme = Theme.of(context).colorScheme;
    final duration = prefersReducedMotion(context)
        ? Duration.zero
        : const Duration(milliseconds: 200);

    return Semantics(
      liveRegion: true,
      label: t('onboarding_step_of', {
        'current': '${page + 1}',
        'total': '$count',
      }),
      child: ExcludeSemantics(
        child: SizedBox(
          height: 24,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < count; i++)
                AnimatedContainer(
                  duration: duration,
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  height: 8,
                  width: i == page ? 24 : 8,
                  decoration: BoxDecoration(
                    color: i == page
                        ? scheme.primary
                        : scheme.primary.withValues(alpha: 0.25),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The intro opened from Settings. It lives on an ordinary pushed route, so
/// the launch redirect (which only looks at consent) never closes it. Done,
/// Skip and Back all return to Settings, and nothing is written.
class ReplayIntroScreen extends ConsumerWidget {
  const ReplayIntroScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    void leave() => Navigator.of(context).pop();

    return GlassScaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: IconButton(
          tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
          icon: const Icon(Icons.close_rounded),
          onPressed: leave,
        ),
      ),
      body: SafeArea(
        child: IntroSlides(
          replay: true,
          onFinished: leave,
          onSkip: leave,
          onBackFromFirst: leave,
        ),
      ),
    );
  }
}
