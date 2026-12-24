import 'package:material_ui/material_ui.dart';

import 'package:the_blue_pocket/core/theme/uni_map_colors.dart';

extension AccentTextColor on ColorScheme {
  /// [primary] for text. Dark mode uses a lighter blue because plain
  /// [primary] is under 4.5:1 on dark surfaces; icons and borders keep
  /// [primary] (3:1 is enough for them).
  Color get primaryText => brightness == Brightness.dark
      ? UniMapColors.primaryBlueLightText
      : primary;
}
