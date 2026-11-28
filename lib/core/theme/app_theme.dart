import 'package:material_ui/material_ui.dart';

import 'package:the_blue_pocket/core/theme/uni_map_colors.dart';

ThemeData buildAppTheme({
  required Brightness brightness,
  required Color primary,
  required Color secondary,
  required Color surface,
}) {
  return ThemeData(
    colorScheme: ColorScheme.fromSeed(
      seedColor: UniMapColors.primaryNavy,
      brightness: brightness,
      primary: primary,
      secondary: secondary,
      surface: surface,
    ),
    useMaterial3: true,
    scaffoldBackgroundColor: Colors.transparent,
    appBarTheme: const AppBarTheme(
      centerTitle: true,
      elevation: 0,
      backgroundColor: Colors.transparent,
    ),
  );
}
