import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:the_blue_pocket/core/theme/uni_map_accents.dart';
import 'package:the_blue_pocket/core/widgets/glass/glass_card.dart';
import 'package:the_blue_pocket/core/widgets/glass/glass_scaffold.dart';
import 'package:the_blue_pocket/features/legal/licenses_screen.dart';
import 'package:the_blue_pocket/features/legal/privacy_policy_screen.dart';
import 'package:the_blue_pocket/features/legal/terms_of_service_screen.dart';
import 'package:the_blue_pocket/l10n/locale_provider.dart';

class LegalScreen extends ConsumerWidget {
  const LegalScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationProvider);
    final scheme = Theme.of(context).colorScheme;

    return GlassScaffold(
      appBar: AppBar(
        title: Text(
          t('legal_title'),
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 20),
        ),
        centerTitle: true,
      ),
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
                  _LegalNavRow(
                    icon: Icons.privacy_tip_outlined,
                    color: UniMapAccents.teal,
                    label: t('legal_privacy_policy'),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const PrivacyPolicyScreen(),
                      ),
                    ),
                  ),
                  Divider(
                    height: 1,
                    indent: 68,
                    color: scheme.outlineVariant.withValues(alpha: 0.2),
                  ),
                  _LegalNavRow(
                    icon: Icons.description_outlined,
                    color: UniMapAccents.blue,
                    label: t('legal_terms'),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const TermsOfServiceScreen(),
                      ),
                    ),
                  ),
                  Divider(
                    height: 1,
                    indent: 68,
                    color: scheme.outlineVariant.withValues(alpha: 0.2),
                  ),
                  _LegalNavRow(
                    icon: Icons.article_outlined,
                    color: UniMapAccents.gold,
                    label: t('legal_licenses'),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const LicensesScreen()),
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

class _LegalNavRow extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final VoidCallback onTap;

  const _LegalNavRow({
    required this.icon,
    required this.color,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return MergeSemantics(
      child: Semantics(
        button: true,
        label: label,
        onTap: onTap,
        child: InkWell(
          onTap: onTap,
          excludeFromSemantics: true,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Icon(icon, size: 18, color: color),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: ExcludeSemantics(
                    child: Text(
                      label,
                      style: TextStyle(
                        fontWeight: FontWeight.w500,
                        fontSize: 15.5,
                        color: scheme.onSurface,
                      ),
                    ),
                  ),
                ),
                ExcludeSemantics(
                  child: Icon(
                    Icons.chevron_right,
                    color: scheme.onSurfaceVariant.withValues(alpha: 0.6),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
