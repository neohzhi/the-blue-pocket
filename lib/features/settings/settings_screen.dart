import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:the_blue_pocket/core/config/app_constants.dart';
import 'package:the_blue_pocket/core/config/app_info.dart';
import 'package:the_blue_pocket/core/theme/uni_map_accents.dart';
import 'package:the_blue_pocket/core/widgets/app_snack_bar.dart';
import 'package:the_blue_pocket/core/widgets/glass/glass_scaffold.dart';
import 'package:the_blue_pocket/core/widgets/grouped_rows.dart';
import 'package:the_blue_pocket/features/about/about_screen.dart';
import 'package:the_blue_pocket/features/hub/customize/customize_hub_links_screen.dart';
import 'package:the_blue_pocket/features/legal/legal_screen.dart';
import 'package:the_blue_pocket/features/onboarding/intro_slides.dart';
import 'package:the_blue_pocket/features/settings/app_data_reset.dart';
import 'package:the_blue_pocket/features/settings/widgets/category_filter_list.dart';
import 'package:the_blue_pocket/features/settings/widgets/language_selector.dart';
import 'package:the_blue_pocket/features/settings/widgets/map_view_selector.dart';
import 'package:the_blue_pocket/features/settings/widgets/nav_row.dart';
import 'package:the_blue_pocket/features/settings/widgets/theme_selector.dart';
import 'package:the_blue_pocket/features/timetable/reminder_settings_screen.dart';
import 'package:the_blue_pocket/features/widgets_shortcuts/widgets_shortcuts_screen.dart';
import 'package:the_blue_pocket/l10n/locale_provider.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _resetting = false;

  Future<void> _resetAppData() async {
    if (_resetting) return;
    _resetting = true;
    try {
      // Resetting swaps the whole app for the first-run screens, so everything
      // needed afterwards is captured before the first await.
      final t = ref.read(localeProvider.notifier).t;
      final messenger = ScaffoldMessenger.of(context);
      final scheme = Theme.of(context).colorScheme;
      final container = ProviderScope.containerOf(context);

      final confirmed = await confirmResetAppData(context, t);
      if (confirmed != true) return;

      final done = await resetAppData(container);
      if (!done) showAppSnackBar(messenger, scheme, t('reset_error'));
    } finally {
      _resetting = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = ref.watch(translationProvider);
    final scheme = Theme.of(context).colorScheme;

    final dynamicBottomPadding = MediaQuery.of(context).padding.bottom + 30.0;

    return GlassScaffold(
      appBar: AppBar(title: Text(t('settings_title')), centerTitle: true),
      body: SafeArea(
        bottom: false,
        child: ListView(
          primary: false,
          physics: const ClampingScrollPhysics(),
          padding: EdgeInsets.fromLTRB(0, 12, 0, dynamicBottomPadding),
          children: [
            SettingsSection(
              title: t('settings_theme_header'),
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16.0),
                child: ThemeSelector(),
              ),
            ),

            const SizedBox(height: 28),

            SettingsSection(
              title: t('settings_language_header'),
              child: const LanguageSelector(),
            ),

            const SizedBox(height: 28),

            SettingsSection(
              title: t('settings_map_view_header'),
              child: const MapViewSelector(),
            ),

            const SizedBox(height: 28),

            SettingsSection(
              title: t('settings_map_filters_header'),
              child: const GroupedCard(child: CategoryFilterList()),
            ),

            const SizedBox(height: 28),

            SettingsSection(
              title: t('settings_timetable_header'),
              child: GroupedCard(
                child: NavRow(
                  icon: Icons.notifications_outlined,
                  iconColor: UniMapAccents.blue,
                  label: t('reminders_title'),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const ReminderSettingsScreen(),
                    ),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 28),

            SettingsSection(
              title: t('settings_widgets_header'),
              child: GroupedCard(
                child: NavRow(
                  icon: Icons.widgets_outlined,
                  iconColor: UniMapAccents.coral,
                  label: t('settings_widgets_row'),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const WidgetsShortcutsScreen(),
                    ),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 28),

            SettingsSection(
              title: t('nav_hub'),
              child: GroupedCard(
                child: NavRow(
                  icon: Icons.tune_rounded,
                  iconColor: UniMapAccents.pink,
                  label: t('settings_hub_links_row'),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const CustomizeHubLinksScreen(),
                    ),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 28),

            SettingsSection(
              title: t('settings_about_header'),
              child: GroupedCard(
                child: Column(
                  children: [
                    NavRow(
                      icon: Icons.info_outline,
                      iconColor: UniMapAccents.blue,
                      label: t('settings_about_app'),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const AboutScreen(),
                        ),
                      ),
                    ),
                    const RowDivider(),
                    NavRow(
                      icon: Icons.gavel_outlined,
                      iconColor: UniMapAccents.slate,
                      label: t('settings_legal'),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const LegalScreen(),
                        ),
                      ),
                    ),
                    const RowDivider(),
                    NavRow(
                      icon: Icons.slideshow_outlined,
                      iconColor: UniMapAccents.violet,
                      label: t('settings_replay_intro'),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const ReplayIntroScreen(),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 28),

            SettingsSection(
              title: t('settings_data_header'),
              child: GroupedCard(
                child: NavRow(
                  icon: Icons.delete_outline_rounded,
                  iconColor: UniMapAccents.red,
                  label: t('settings_reset_data'),
                  showChevron: false,
                  destructive: true,
                  onTap: _resetAppData,
                ),
              ),
            ),

            const SizedBox(height: 24),

            Center(
              child: Text(
                '$kAppName · ${t('about_version_label', {'version': AppInfo.version})}',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  color: scheme.onSurfaceVariant.withValues(alpha: 0.6),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
