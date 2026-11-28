import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:the_blue_pocket/core/widgets/glass/glass_scaffold.dart';
import 'package:the_blue_pocket/features/hub/hub_launcher.dart';
import 'package:the_blue_pocket/features/hub/hub_links.dart';
import 'package:the_blue_pocket/features/hub/providers/hub_layout_provider.dart';
import 'package:the_blue_pocket/features/hub/widgets/academic_links_grid.dart';
import 'package:the_blue_pocket/features/hub/widgets/emergency_card.dart';
import 'package:the_blue_pocket/features/hub/widgets/hub_section_title.dart';
import 'package:the_blue_pocket/features/hub/widgets/secure_banner.dart';
import 'package:the_blue_pocket/features/hub/widgets/social_links_row.dart';
import 'package:the_blue_pocket/l10n/locale_provider.dart';

class HubScreen extends ConsumerStatefulWidget {
  const HubScreen({super.key});

  @override
  ConsumerState<HubScreen> createState() => _HubScreenState();
}

class _HubScreenState extends ConsumerState<HubScreen> {
  bool _showSecureBanner = false;

  @override
  void initState() {
    super.initState();
    _loadBannerState();
  }

  Future<void> _loadBannerState() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      if (mounted) {
        setState(() {
          _showSecureBanner = !(prefs.getBool('hide_secure_banner') ?? false);
        });
      }
    } catch (_) {
      // Keep the banner visible if local storage is unavailable.
    }
  }

  Future<void> _dismissBanner() async {
    setState(() {
      _showSecureBanner = false;
    });

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('hide_secure_banner', true);
    } catch (_) {
      // The dismissal still applies for the current session.
    }
  }

  Future<void> _launchUrlString(
    BuildContext context,
    String rawUrl,
    String title,
  ) => openExternalLink(
    context,
    t: ref.read(localeProvider.notifier).t,
    rawUrl: rawUrl,
    title: title,
  );

  @override
  Widget build(BuildContext context) {
    final t = ref.watch(translationProvider);
    final scheme = Theme.of(context).colorScheme;
    final dynamicBottomPadding = MediaQuery.of(context).padding.bottom + 30.0;

    return GlassScaffold(
      appBar: AppBar(
        title: Text(
          t('hub_title'),
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 20),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        bottom: false,
        child: ListView(
          physics: const ClampingScrollPhysics(),
          padding: EdgeInsets.fromLTRB(16, 4, 16, dynamicBottomPadding),
          children: [
            if (_showSecureBanner) ...[
              SecureBanner(
                message: t('hub_secure_note'),
                dismissLabel: t('common_dismiss'),
                onDismiss: _dismissBanner,
              ),
              const SizedBox(height: 20),
            ],
            HubSectionTitle(
              text: t('hub_section_academic'),
              color: scheme.primary,
            ),
            const SizedBox(height: 12),
            AcademicLinksGrid(
              links: ref.watch(visibleAcademicLinksProvider),
              t: t,
              onOpen: (link) =>
                  _launchUrlString(context, link.url, t(link.titleKey)),
            ),
            const SizedBox(height: 24),
            HubSectionTitle(
              text: t('hub_section_emergency'),
              color: scheme.error,
            ),
            const SizedBox(height: 12),
            for (final link in kEmergencyLinks) ...[
              EmergencyCard(
                title: t(link.titleKey),
                subtitle: t(link.subtitleKey),
                icon: link.icon,
                onTap: () =>
                    _launchUrlString(context, link.url, t(link.titleKey)),
              ),
              const SizedBox(height: 10),
            ],
            const SizedBox(height: 24),
            HubSectionTitle(
              text: t('hub_section_social'),
              color: scheme.primary,
            ),
            const SizedBox(height: 12),
            SocialLinksRow(
              links: kSocialLinks,
              onOpen: (link) {
                HapticFeedback.selectionClick();
                _launchUrlString(context, link.url, link.name);
              },
            ),
          ],
        ),
      ),
    );
  }
}
