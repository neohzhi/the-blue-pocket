import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:the_blue_pocket/core/theme/accent_text.dart';
import 'package:the_blue_pocket/core/widgets/glass/glass_scaffold.dart';
import 'package:the_blue_pocket/features/hub/hub_launcher.dart';
import 'package:the_blue_pocket/features/hub/hub_links.dart';
import 'package:the_blue_pocket/features/hub/providers/hub_layout_provider.dart';
import 'package:the_blue_pocket/features/hub/providers/hub_secure_banner_provider.dart';
import 'package:the_blue_pocket/features/hub/widgets/academic_links_grid.dart';
import 'package:the_blue_pocket/features/hub/widgets/emergency_card.dart';
import 'package:the_blue_pocket/features/hub/widgets/hub_section_title.dart';
import 'package:the_blue_pocket/features/hub/widgets/secure_banner.dart';
import 'package:the_blue_pocket/features/hub/widgets/social_links_row.dart';
import 'package:the_blue_pocket/features/timetable/widgets/next_class_card.dart';
import 'package:the_blue_pocket/l10n/l10n.dart';
import 'package:the_blue_pocket/l10n/locale_provider.dart';

class HubScreen extends ConsumerWidget {
  const HubScreen({super.key});

  Future<void> _launchUrlString(
    BuildContext context,
    WidgetRef ref,
    String rawUrl,
    String title,
  ) => openExternalLink(
    context,
    t: ref.read(localeProvider.notifier).t,
    rawUrl: rawUrl,
    title: title,
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationProvider);
    final l10n = context.l10n;
    final showSecureBanner = ref.watch(hubSecureBannerProvider);
    final scheme = Theme.of(context).colorScheme;
    final dynamicBottomPadding = MediaQuery.of(context).padding.bottom + 30.0;

    return GlassScaffold(
      appBar: AppBar(title: Text(t('hub_title')), centerTitle: true),
      body: SafeArea(
        bottom: false,
        child: ListView(
          primary: false,
          physics: const ClampingScrollPhysics(),
          padding: EdgeInsets.fromLTRB(16, 4, 16, dynamicBottomPadding),
          children: [
            if (showSecureBanner) ...[
              SecureBanner(
                message: t('hub_secure_note'),
                dismissLabel: t('common_dismiss'),
                onDismiss: () =>
                    ref.read(hubSecureBannerProvider.notifier).dismiss(),
              ),
              const SizedBox(height: 20),
            ],
            const NextClassCard(),
            HubSectionTitle(
              text: t('hub_section_academic'),
              color: scheme.primaryText,
            ),
            const SizedBox(height: 12),
            AcademicLinksGrid(
              links: ref.watch(visibleAcademicLinksProvider),
              onOpen: (link) =>
                  _launchUrlString(context, ref, link.url, link.title(l10n)),
            ),
            const SizedBox(height: 24),
            HubSectionTitle(
              text: t('hub_section_emergency'),
              color: scheme.error,
            ),
            const SizedBox(height: 12),
            for (final link in kEmergencyLinks) ...[
              EmergencyCard(
                title: link.title(l10n),
                subtitle: link.subtitle(l10n),
                icon: link.icon,
                onTap: () =>
                    _launchUrlString(context, ref, link.url, link.title(l10n)),
              ),
              const SizedBox(height: 10),
            ],
            const SizedBox(height: 24),
            HubSectionTitle(
              text: t('hub_section_social'),
              color: scheme.primaryText,
            ),
            const SizedBox(height: 12),
            SocialLinksRow(
              links: kSocialLinks,
              onOpen: (link) {
                HapticFeedback.selectionClick();
                _launchUrlString(context, ref, link.url, link.name);
              },
            ),
          ],
        ),
      ),
    );
  }
}
