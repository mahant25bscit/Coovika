import 'package:material_ui/material_ui.dart';

import '../../model/recipe.dart';
import '../../model/recipe_region.dart';

abstract final class RecipeVisuals {
  static IconData iconFor(Recipe recipe) {
    return switch (recipe.category.id) {
      'breakfast' => Icons.breakfast_dining_outlined,
      'sweets' => Icons.bakery_dining_outlined,
      'vegetarian' => Icons.eco_outlined,
      _ => Icons.restaurant_outlined,
    };
  }

  static IconData iconForRegion(RecipeRegion region) {
    return switch (region.id) {
      'chettinad' => Icons.local_fire_department_outlined,
      'kongunadu' => Icons.grass_outlined,
      'malabar' => Icons.water_outlined,
      'madurai' => Icons.storefront_outlined,
      _ => Icons.place_outlined,
    };
  }
}
