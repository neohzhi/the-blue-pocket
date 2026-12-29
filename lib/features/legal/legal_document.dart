import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:the_blue_pocket/core/config/app_constants.dart';
import 'package:the_blue_pocket/core/widgets/app_snack_bar.dart';
import 'package:the_blue_pocket/features/legal/legal_content.dart';
import 'package:the_blue_pocket/features/legal/legal_model.dart';
import 'package:the_blue_pocket/l10n/l10n.dart';

export 'package:the_blue_pocket/features/legal/legal_model.dart';

/// Reads one [LegalDocument]: headings are announced as headings, the text can
/// be selected, and the app bar can copy the whole document or write to support.
class LegalDocumentScreen extends ConsumerWidget {
  final LegalDocument document;
  final Future<bool> Function(Uri) launchEmail;

  const LegalDocumentScreen({
    super.key,
    required this.document,
    this.launchEmail = launchUrl,
  });

  Future<void> _copy(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    final scheme = Theme.of(context).colorScheme;
    final l10n = ref.read(l10nProvider);

    final lastUpdated = formatLegalLastUpdated(
      kLegalLastUpdatedDate,
      locale: Localizations.localeOf(context),
    );
    await Clipboard.setData(
      ClipboardData(
        text: document.toPlainText(
          lastUpdated: lastUpdated,
          lastUpdatedLine: l10n.legal_last_updated(lastUpdated),
        ),
      ),
    );
    showAppSnackBar(messenger, scheme, l10n.legal_copied);
  }

  /// Opens a new message in the person's mail app. Needs no permission: it hands
  /// a `mailto:` link to the system. With no mail app it copies the address.
  Future<void> _emailSupport(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    final scheme = Theme.of(context).colorScheme;
    final l10n = ref.read(l10nProvider);

    final uri = Uri(
      scheme: 'mailto',
      path: kSupportEmail,
      query: 'subject=${Uri.encodeComponent(document.title)}',
    );

    var opened = false;
    try {
      opened = await launchEmail(uri);
    } catch (e, st) {
      debugPrint('Opening mail app failed: $e\n$st');
    }

    if (!opened) {
      await Clipboard.setData(const ClipboardData(text: kSupportEmail));
      showAppSnackBar(
        messenger,
        scheme,
        l10n.legal_email_copied(kSupportEmail),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final l10n = context.l10n;

    return Scaffold(
      backgroundColor: scheme.surface,
      appBar: AppBar(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            tooltip: l10n.legal_copy,
            icon: const Icon(Icons.copy_rounded),
            onPressed: () => _copy(context, ref),
          ),
          IconButton(
            tooltip: l10n.legal_email_support,
            icon: const Icon(Icons.mail_outline_rounded),
            onPressed: () => _emailSupport(context, ref),
          ),
        ],
      ),
      body: SafeArea(
        child: SelectionArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
            children: [
              Semantics(
                header: true,
                child: Text(
                  document.title,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                l10n.legal_last_updated(
                  formatLegalLastUpdated(
                    kLegalLastUpdatedDate,
                    locale: Localizations.localeOf(context),
                  ),
                ),
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 14),
              _RichParagraph(
                text: document.intro,
                baseColor: scheme.onSurfaceVariant,
              ),
              const SizedBox(height: 20),
              for (final section in document.sections) ...[
                _LegalSectionCard(section: section, scheme: scheme),
                const SizedBox(height: 14),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _LegalSectionCard extends StatelessWidget {
  final LegalSection section;
  final ColorScheme scheme;

  const _LegalSectionCard({required this.section, required this.scheme});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: scheme.surfaceContainerHighest.withValues(alpha: 0.35),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  constraints: const BoxConstraints(
                    minWidth: 28,
                    minHeight: 28,
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: scheme.primary,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    section.number,
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: scheme.onPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: Semantics(
                      header: true,
                      child: Text(
                        section.title,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            for (final line in section.lines)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: line.startsWith('• ')
                    ? _BulletLine(
                        text: line.substring(2),
                        color: scheme.onSurfaceVariant,
                      )
                    : _RichParagraph(
                        text: line,
                        baseColor: scheme.onSurfaceVariant,
                      ),
              ),
          ],
        ),
      ),
    );
  }
}

class _BulletLine extends StatelessWidget {
  final String text;
  final Color color;

  const _BulletLine({required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 6, right: 10),
          child: Container(
            width: 5,
            height: 5,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
        ),
        Expanded(
          child: _RichParagraph(text: text, baseColor: color),
        ),
      ],
    );
  }
}

/// Renders text where segments wrapped in **double asterisks**
/// are shown bold, e.g. "**What we collect:** GPS data...".
class _RichParagraph extends StatelessWidget {
  final String text;
  final Color baseColor;

  const _RichParagraph({required this.text, required this.baseColor});

  @override
  Widget build(BuildContext context) {
    final baseStyle = TextStyle(fontSize: 14, height: 1.5, color: baseColor);
    final boldStyle = baseStyle.copyWith(
      fontWeight: FontWeight.w700,
      color: Theme.of(context).colorScheme.onSurface,
    );

    final parts = text.split('**');
    final spans = <TextSpan>[];
    for (int i = 0; i < parts.length; i++) {
      if (parts[i].isEmpty) continue;
      spans.add(
        TextSpan(text: parts[i], style: i.isOdd ? boldStyle : baseStyle),
      );
    }

    return Text.rich(TextSpan(children: spans, style: baseStyle));
  }
}
