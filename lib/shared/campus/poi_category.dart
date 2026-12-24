import 'package:material_ui/material_ui.dart';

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

  String get labelKey {
    switch (this) {
      case PoiCategory.academic:
        return 'poi_category_academic';
      case PoiCategory.services:
        return 'poi_category_services';
      case PoiCategory.food:
        return 'poi_category_food';
      case PoiCategory.residential:
        return 'poi_category_residential';
    }
  }
}
