import 'package:material_ui/material_ui.dart';

import 'package:the_blue_pocket/l10n/app_localizations.dart';

/// A POI category; picks the default pin icon and drives the Settings show/hide
/// filters.
enum PoiCategory { academic, services, food, residential }

extension PoiCategoryMeta on PoiCategory {
  IconData get icon => switch (this) {
    PoiCategory.academic => Icons.school_rounded,
    PoiCategory.services => Icons.miscellaneous_services_rounded,
    PoiCategory.food => Icons.restaurant_rounded,
    PoiCategory.residential => Icons.home_work_rounded,
  };

  String localizedLabel(AppLocalizations l10n) => switch (this) {
    PoiCategory.academic => l10n.poi_category_academic,
    PoiCategory.services => l10n.poi_category_services,
    PoiCategory.food => l10n.poi_category_food,
    PoiCategory.residential => l10n.poi_category_residential,
  };
}
