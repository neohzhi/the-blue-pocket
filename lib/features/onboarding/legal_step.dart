import 'package:flutter/gestures.dart' show TapGestureRecognizer;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/semantics.dart' show AttributedString;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:the_blue_pocket/core/config/app_constants.dart';
import 'package:the_blue_pocket/core/theme/accent_text.dart';
import 'package:the_blue_pocket/core/widgets/app_snack_bar.dart';
import 'package:the_blue_pocket/core/widgets/glass/glass_card.dart';
import 'package:the_blue_pocket/core/widgets/grouped_rows.dart';
import 'package:the_blue_pocket/features/consent/providers/consent_provider.dart';
import 'package:the_blue_pocket/features/legal/privacy_policy_screen.dart';
import 'package:the_blue_pocket/features/legal/terms_of_service_screen.dart';
import 'package:the_blue_pocket/features/onboarding/onboarding_page.dart';
import 'package:the_blue_pocket/features/settings/widgets/nav_row.dart';
import 'package:the_blue_pocket/l10n/locale_provider.dart';

/// Last step: the unofficial-app notice, the two legal documents and the consent
/// checkbox. The hero stands in for a title; an "EN" badge on each document row
/// says the documents are in English. With [reconsent] (someone who accepted an
/// older version) a short "we updated the documents" notice leads.
///
/// The button stays disabled until the box is ticked. If the consent cannot be
/// saved, the person stays here with an error notice and can try again.
class LegalStep extends ConsumerStatefulWidget {
  final bool reconsent;

  const LegalStep({super.key, this.reconsent = false});

  @override
  ConsumerState<LegalStep> createState() => _LegalStepState();
}

class _LegalStepState extends ConsumerState<LegalStep> {
  bool _agreed = false;
  bool _busy = false;

  Future<void> _agree() async {
    // Accepting flips consentProvider at once, which swaps this whole flow for the
    // app, so everything needed afterwards is captured first.
    final messenger = ScaffoldMessenger.maybeOf(context);
    final scheme = Theme.of(context).colorScheme;
    final warning = ref.read(localeProvider.notifier).t('consent_err_save');

    setState(() => _busy = true);
    final saved = await ref.read(consentProvider.notifier).accept();

    if (saved) return;

    // Not saved: stay on this screen, say so, and let the person retry.
    if (messenger != null) showAppSnackBar(messenger, scheme, warning);
    if (mounted) setState(() => _busy = false);
  }

  void _open(Widget screen) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
  }

  @override
  Widget build(BuildContext context) {
    final t = ref.watch(translationProvider);
    final scheme = Theme.of(context).colorScheme;
    final englishNote = t('consent_docs_english_note');

    return OnboardingPage(
      hero: OnboardingHero(
        icon: Icons.verified_user_rounded,
        semanticLabel: AttributedString(t('consent_title')),
      ),
      action: OnboardingButton(
        label: t('consent_agree'),
        icon: Icons.check_rounded,
        busy: _busy,
        onPressed: _agreed && !_busy ? _agree : null,
      ),
      children: [
        if (widget.reconsent) _NoticeCard(text: t('consent_updated_notice')),
        _NoticeCard(text: t('consent_body', {'appName': kAppName})),
        GroupedCard(
          child: Column(
            children: [
              NavRow(
                icon: Icons.description_outlined,
                iconColor: scheme.primary,
                label: t('consent_tos'),
                hint: englishNote,
                trailing: const _EnglishBadge(),
                onTap: () => _open(const TermsOfServiceScreen()),
              ),
              const RowDivider(),
              NavRow(
                icon: Icons.privacy_tip_outlined,
                iconColor: scheme.primary,
                label: t('consent_privacy'),
                hint: englishNote,
                trailing: const _EnglishBadge(),
                onTap: () => _open(const PrivacyPolicyScreen()),
              ),
            ],
          ),
        ),
        _AgreeRow(
          agreed: _agreed,
          label: t('consent_checkbox'),
          termsText: t('consent_tos'),
          privacyText: t('consent_privacy'),
          onOpenTerms: () => _open(const TermsOfServiceScreen()),
          onOpenPrivacy: () => _open(const PrivacyPolicyScreen()),
          onChanged: (value) => setState(() => _agreed = value),
        ),
        Text(
          t('consent_decline_hint'),
          style: TextStyle(
            fontSize: 12.5,
            height: 1.4,
            color: scheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _NoticeCard extends StatelessWidget {
  final String text;

  const _NoticeCard({required this.text});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return GlassCard(
      borderRadius: 18,
      enableBlur: false,
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ExcludeSemantics(
            child: Icon(Icons.info_outline_rounded, color: scheme.primary),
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

class _EnglishBadge extends StatelessWidget {
  const _EnglishBadge();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: scheme.primary.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.translate_rounded, size: 14, color: scheme.primary),
          const SizedBox(width: 4),
          Text(
            'EN',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: scheme.primaryText,
            ),
          ),
        ],
      ),
    );
  }
}

/// One merged checkbox node; otherwise screen readers announce the label twice.
///
/// The whole row toggles the box, except the names of the two documents inside
/// the label: those open them instead. The names are found inside the
/// translated label, so a translation that words them differently simply shows
/// no inline link (the two document rows above still open them). The links are
/// not separate screen-reader targets, which is why those rows exist.
class _AgreeRow extends StatefulWidget {
  final bool agreed;
  final String label;
  final String termsText;
  final String privacyText;
  final VoidCallback onOpenTerms;
  final VoidCallback onOpenPrivacy;
  final ValueChanged<bool> onChanged;

  const _AgreeRow({
    required this.agreed,
    required this.label,
    required this.termsText,
    required this.privacyText,
    required this.onOpenTerms,
    required this.onOpenPrivacy,
    required this.onChanged,
  });

  @override
  State<_AgreeRow> createState() => _AgreeRowState();
}

class _AgreeRowState extends State<_AgreeRow> {
  late final TapGestureRecognizer _termsTap;
  late final TapGestureRecognizer _privacyTap;

  @override
  void initState() {
    super.initState();
    _termsTap = TapGestureRecognizer()..onTap = () => widget.onOpenTerms();
    _privacyTap = TapGestureRecognizer()..onTap = () => widget.onOpenPrivacy();
  }

  @override
  void dispose() {
    _termsTap.dispose();
    _privacyTap.dispose();
    super.dispose();
  }

  /// The label as spans, with each document name that appears in it turned into
  /// a link.
  List<InlineSpan> _spans(TextStyle link) {
    final found = <({int start, String text, TapGestureRecognizer tap})>[];
    for (final (text, tap) in [
      (widget.termsText, _termsTap),
      (widget.privacyText, _privacyTap),
    ]) {
      final start = text.isEmpty ? -1 : widget.label.indexOf(text);
      if (start >= 0) found.add((start: start, text: text, tap: tap));
    }
    found.sort((a, b) => a.start.compareTo(b.start));

    final spans = <InlineSpan>[];
    var cursor = 0;
    for (final item in found) {
      if (item.start < cursor) continue; // overlapping names: keep the first
      if (item.start > cursor) {
        spans.add(TextSpan(text: widget.label.substring(cursor, item.start)));
      }
      spans.add(TextSpan(text: item.text, style: link, recognizer: item.tap));
      cursor = item.start + item.text.length;
    }
    if (cursor < widget.label.length) {
      spans.add(TextSpan(text: widget.label.substring(cursor)));
    }
    return spans;
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final agreed = widget.agreed;
    final base = TextStyle(fontSize: 14, color: scheme.onSurface);
    // Bold and underlined in the text colour: a link cue that does not depend
    // on an accent colour keeping 4.5:1 on every surface.
    final link = base.copyWith(
      fontWeight: FontWeight.w700,
      decoration: TextDecoration.underline,
    );

    return GlassCard(
      borderRadius: 14,
      enableBlur: false,
      showShadow: false,
      padding: EdgeInsets.zero,
      fillColor: agreed
          ? scheme.primary.withValues(alpha: 0.12)
          : Colors.transparent,
      child: MergeSemantics(
        child: Semantics(
          checked: agreed,
          label: widget.label,
          onTap: () => widget.onChanged(!agreed),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () => widget.onChanged(!agreed),
            excludeFromSemantics: true,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 56),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 4, 16, 4),
                child: Row(
                  children: [
                    ExcludeSemantics(
                      child: Checkbox(
                        value: agreed,
                        onChanged: (value) => widget.onChanged(value ?? false),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: ExcludeSemantics(
                        child: Text.rich(
                          TextSpan(style: base, children: _spans(link)),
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
    );
  }
}
