import 'package:material_ui/material_ui.dart';

import '../../data/sources/sample_categories.dart';

/// Maps the serialisable `iconKey` stored with each category to a Material
/// icon. Keeping icons out of the data layer keeps SQLite/JSON clean.
IconData categoryIconData(String iconKey) {
  return switch (iconKey) {
    'breakfast' => Icons.free_breakfast_rounded,
    'lunch' => Icons.lunch_dining_rounded,
    'dinner' => Icons.dinner_dining_rounded,
    'snacks' => Icons.cookie_rounded,
    'sweets' => Icons.icecream_rounded,
    'festival' => Icons.celebration_rounded,
    'vegetarian' => Icons.eco_rounded,
    'non_vegetarian' => Icons.kebab_dining_rounded,
    'regional' => Icons.explore_rounded,
    _ => Icons.restaurant_menu_rounded,
  };
}

IconData recipeCategoryIcon(String categoryId) {
  final category = SampleCategories.byId(categoryId);
  return categoryIconData(category?.iconKey ?? categoryId);
}
