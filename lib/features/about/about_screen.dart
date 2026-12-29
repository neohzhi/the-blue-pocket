import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, visibleForTesting;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:the_blue_pocket/core/config/app_constants.dart';
import 'package:the_blue_pocket/core/config/app_info.dart';
import 'package:the_blue_pocket/core/theme/uni_map_accents.dart';
import 'package:the_blue_pocket/core/theme/uni_map_colors.dart';
import 'package:the_blue_pocket/core/widgets/app_snack_bar.dart';
import 'package:the_blue_pocket/core/widgets/glass/glass_card.dart';
import 'package:the_blue_pocket/core/widgets/glass/glass_scaffold.dart';
import 'package:the_blue_pocket/core/widgets/glass/glass_shadows.dart';
import 'package:the_blue_pocket/core/widgets/grouped_rows.dart';
import 'package:the_blue_pocket/features/settings/widgets/nav_row.dart';
import 'package:the_blue_pocket/l10n/locale_provider.dart';

/// Encodes [params] as a mailto query string. `Uri.encodeComponent` keeps
/// spaces as %20 (the `queryParameters` encoder would emit `+`, which mail
/// apps show literally).
String _encodeQuery(Map<String, String> params) => params.entries
    .map((e) => '${Uri.encodeComponent(e.key)}=${Uri.encodeComponent(e.value)}')
    .join('&');

/// Builds the `mailto:` URI for user feedback. The subject and technical labels
/// stay in English for triage; [prompt] follows the active app language.
@visibleForTesting
Uri buildFeedbackEmailUri({
  required String prompt,
  required String version,
  required String platformName,
}) => Uri(
  scheme: 'mailto',
  path: kSupportEmail,
  query: _encodeQuery({
    'subject': '$kAppName - Feedback / Issue Report',
    'body':
        'App Version: $version\n'
        'Device OS: $platformName\n\n'
        '$prompt\n',
  }),
);

class AboutScreen extends ConsumerWidget {
  const AboutScreen({super.key});

  /// Opens the user's mail app with a pre-filled report. The body contains
  /// only the app version and OS name, and nothing is sent until the user
  /// sends the email themselves. If no mail app can handle it, the address is
  /// shown with a one-tap copy action instead.
  Future<void> _sendFeedback(BuildContext context, Translate t) async {
    final messenger = ScaffoldMessenger.of(context);
    final platformName = kIsWeb ? 'web' : defaultTargetPlatform.name;
    final uri = buildFeedbackEmailUri(
      prompt: t('about_feedback_prompt'),
      version: AppInfo.version,
      platformName: platformName,
    );

    var launched = false;
    try {
      launched = await launchUrl(uri);
    } catch (_) {
      launched = false;
    }
    if (launched || !context.mounted) return;
    final scheme = Theme.of(context).colorScheme;

    showAppSnackBar(
      messenger,
      scheme,
      t('about_email_launch_failed', {'email': kSupportEmail}),
      actionLabel: t('about_email_copy'),
      onAction: () async {
        await Clipboard.setData(const ClipboardData(text: kSupportEmail));
        showAppSnackBar(messenger, scheme, t('about_email_copied'));
      },
    );
  }

  Future<void> _copyVersion(BuildContext context, Translate t) async {
    final messenger = ScaffoldMessenger.of(context);
    final scheme = Theme.of(context).colorScheme;
    await Clipboard.setData(
      ClipboardData(text: '$kAppName ${AppInfo.version}'),
    );
    showAppSnackBar(messenger, scheme, t('about_version_copied'));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationProvider);
    final scheme = Theme.of(context).colorScheme;
    final version = AppInfo.version;

    return GlassScaffold(
      appBar: AppBar(title: Text(t('about_title')), centerTitle: true),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          children: [
            _AppHeader(
              t: t,
              version: version,
              onCopyVersion: () => _copyVersion(context, t),
            ),
            const SizedBox(height: 28),

            // Tagline, description and the "not an official app" notice.
            GlassCard(
              borderRadius: 20,
              enableBlur: false,
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    t('about_tagline'),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    t('about_description'),
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.5,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Divider(
                    height: 1,
                    color: scheme.outlineVariant.withValues(alpha: 0.3),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ExcludeSemantics(
                        child: Icon(
                          Icons.info_outline,
                          size: 18,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          t('about_independent_note'),
                          style: TextStyle(
                            fontSize: 12.5,
                            height: 1.45,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),
            SectionHeaderLabel(title: t('about_features_header')),
            GlassCard(
              borderRadius: 20,
              enableBlur: false,
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  _FeatureRow(
                    icon: Icons.map_outlined,
                    color: UniMapAccents.blue,
                    title: t('about_feature_maps_title'),
                    description: t('about_feature_maps_desc'),
                  ),
                  const RowDivider(),
                  _FeatureRow(
                    icon: Icons.directions_bus_filled_outlined,
                    color: UniMapAccents.green,
                    title: t('about_feature_transit_title'),
                    description: t('about_feature_transit_desc'),
                  ),
                  const RowDivider(),
                  _FeatureRow(
                    icon: Icons.calendar_month_outlined,
                    color: UniMapAccents.violet,
                    title: t('about_feature_timetable_title'),
                    description: t('about_feature_timetable_desc'),
                  ),
                  const RowDivider(),
                  _FeatureRow(
                    icon: Icons.widgets_outlined,
                    color: UniMapAccents.coral,
                    title: t('about_feature_widgets_title'),
                    description: t('about_feature_widgets_desc'),
                  ),
                  const RowDivider(),
                  _FeatureRow(
                    icon: Icons.apps_outlined,
                    color: UniMapAccents.pink,
                    title: t('about_feature_hub_title'),
                    description: t('about_feature_hub_desc'),
                  ),
                  const RowDivider(),
                  _FeatureRow(
                    icon: Icons.emergency_outlined,
                    color: UniMapAccents.red,
                    title: t('about_feature_emergency_title'),
                    description: t('about_feature_emergency_desc'),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),
            GlassCard(
              borderRadius: 20,
              enableBlur: false,
              padding: EdgeInsets.zero,
              child: NavRow(
                icon: Icons.mail_outline,
                iconColor: scheme.primary,
                label: t('about_feedback_label'),
                subtitle: kSupportEmail,
                onTap: () => _sendFeedback(context, t),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AppHeader extends StatelessWidget {
  final Translate t;
  final String version;
  final VoidCallback onCopyVersion;

  const _AppHeader({
    required this.t,
    required this.version,
    required this.onCopyVersion,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final iconCachePx = (56 * MediaQuery.devicePixelRatioOf(context))
        .round()
        .clamp(1, 256);
    final versionLabel = t('about_version_label', {'version': version});
    return Column(
      children: [
        Container(
          width: 88,
          height: 88,
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              colors: [
                UniMapColors.primaryBlue.withValues(alpha: 0.4),
                UniMapColors.accentGold.withValues(alpha: 0.4),
              ],
            ),
            boxShadow: glassDiffuseShadows(context),
          ),
          child: Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Theme.of(context).brightness == Brightness.dark
                  ? UniMapColors.surfaceDarkCard
                  : Colors.white,
            ),
            padding: const EdgeInsets.all(12),
            // Decorative app icon; the app name is provided as text below.
            child: ExcludeSemantics(
              child: Image.asset(
                'assets/icons/pin_rounded_256.png',
                cacheWidth: iconCachePx,
                cacheHeight: iconCachePx,
                errorBuilder: (context, error, stackTrace) => const Icon(
                  Icons.map_rounded,
                  size: 40,
                  color: UniMapColors.primaryBlue,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),
        Semantics(
          header: true,
          child: const Text(
            kAppName,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
          ),
        ),
        const SizedBox(height: 2),
        // Tap to copy the version, handy when reporting an issue.
        Semantics(
          button: true,
          label: versionLabel,
          onTap: onCopyVersion,
          excludeSemantics: true,
          child: InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: onCopyVersion,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Center(
                  widthFactor: 1,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          versionLabel,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Icon(
                        Icons.copy_rounded,
                        size: 14,
                        color: scheme.onSurfaceVariant.withValues(alpha: 0.75),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _FeatureRow extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String description;

  const _FeatureRow({
    required this.icon,
    required this.color,
    required this.title,
    required this.description,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ExcludeSemantics(
            child: RowIconBadge(icon: icon, color: color),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  description,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.4,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
