import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:the_blue_pocket/core/theme/uni_map_accents.dart';
import 'package:the_blue_pocket/core/widgets/glass/glass_card.dart';
import 'package:the_blue_pocket/core/widgets/glass/glass_scaffold.dart';
import 'package:the_blue_pocket/core/widgets/grouped_rows.dart';
import 'package:the_blue_pocket/features/legal/licenses_screen.dart';
import 'package:the_blue_pocket/features/legal/privacy_policy_screen.dart';
import 'package:the_blue_pocket/features/legal/terms_of_service_screen.dart';
import 'package:the_blue_pocket/features/settings/widgets/nav_row.dart';
import 'package:the_blue_pocket/l10n/locale_provider.dart';

class LegalScreen extends ConsumerWidget {
  const LegalScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationProvider);
    final scheme = Theme.of(context).colorScheme;

    return GlassScaffold(
      appBar: AppBar(title: Text(t('legal_title')), centerTitle: true),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              t('legal_hub_intro'),
              style: TextStyle(
                fontSize: 13,
                color: scheme.onSurfaceVariant,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 16),
            GlassCard(
              borderRadius: 20,
              enableBlur: false,
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  NavRow(
                    icon: Icons.privacy_tip_outlined,
                    iconColor: UniMapAccents.teal,
                    label: t('legal_privacy_policy'),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const PrivacyPolicyScreen(),
                      ),
                    ),
                  ),
                  const RowDivider(),
                  NavRow(
                    icon: Icons.description_outlined,
                    iconColor: UniMapAccents.blue,
                    label: t('legal_terms'),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const TermsOfServiceScreen(),
                      ),
                    ),
                  ),
                  const RowDivider(),
                  NavRow(
                    icon: Icons.article_outlined,
                    iconColor: UniMapAccents.gold,
                    label: t('legal_licenses'),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const LicensesScreen(),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
