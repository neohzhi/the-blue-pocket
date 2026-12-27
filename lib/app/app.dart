import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:the_blue_pocket/app/root_shell.dart';
import 'package:the_blue_pocket/core/theme/app_theme.dart';
import 'package:the_blue_pocket/core/theme/theme_provider.dart';
import 'package:the_blue_pocket/core/theme/uni_map_colors.dart';
import 'package:the_blue_pocket/l10n/app_language.dart';
import 'package:the_blue_pocket/l10n/app_localizations.dart';
import 'package:the_blue_pocket/l10n/locale_provider.dart';

class TheBluePocketApp extends ConsumerWidget {
  const TheBluePocketApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeProvider);
    final localeOverride = ref.watch(localeOverrideProvider);

    return MaterialApp(
      title: 'The Blue Pocket',
      debugShowCheckedModeBanner: false,
      themeMode: themeMode,

      locale: localeOverride?.locale,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: kSupportedLocales,
      localeListResolutionCallback: resolveAppLocaleList,

      theme: buildAppTheme(
        brightness: Brightness.light,
        primary: UniMapColors.primaryBlue,
        secondary: UniMapColors.accentGoldMuted,
        surface: UniMapColors.surfaceLight,
      ),
      darkTheme: buildAppTheme(
        brightness: Brightness.dark,
        primary: UniMapColors.primaryBlueLight,
        secondary: UniMapColors.accentGold,
        surface: UniMapColors.surfaceDark,
      ),

      home: const RootShell(),
    );
  }
}
