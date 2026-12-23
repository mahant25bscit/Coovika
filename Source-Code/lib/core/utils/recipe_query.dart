import '../../data/sources/sample_categories.dart';
import '../../models/recipe.dart';

/// Dietary filter options used on the Explore screen.
enum DietaryFilter { all, vegetarian, nonVegetarian }

extension DietaryFilterLabel on DietaryFilter {
  String get label => switch (this) {
        DietaryFilter.all => 'All diets',
        DietaryFilter.vegetarian => 'Vegetarian',
        DietaryFilter.nonVegetarian => 'Non-Vegetarian',
      };
}

/// Sort options for recipe lists.
enum RecipeSortOption { featured, nameAZ, nameZA, quickest, newest }

extension RecipeSortOptionLabel on RecipeSortOption {
  String get label => switch (this) {
        RecipeSortOption.featured => 'Featured first',
        RecipeSortOption.nameAZ => 'Name A–Z',
        RecipeSortOption.nameZA => 'Name Z–A',
        RecipeSortOption.quickest => 'Quickest first',
        RecipeSortOption.newest => 'Newest first',
      };
}

/// Pure search, filter and sort logic shared by Home, Explore, Categories and
/// Favourites. Keeping it free of Flutter dependencies makes it easy to test.
abstract final class RecipeQuery {
  /// Whether [recipe] belongs to a category id.
  ///
  /// The `vegetarian` and `non_vegetarian` categories are dietary views, so
  /// they match recipes by their vegetarian flag rather than primary course.
  static bool matchesCategory(Recipe recipe, String? categoryId) {
    if (categoryId == null || categoryId.isEmpty) return true;
    if (categoryId == SampleCategories.vegetarian) return recipe.isVegetarian;
    if (categoryId == SampleCategories.nonVegetarian) {
      return !recipe.isVegetarian;
    }
    return recipe.category == categoryId;
  }

  static bool matchesDietary(Recipe recipe, DietaryFilter dietary) {
    return switch (dietary) {
      DietaryFilter.all => true,
      DietaryFilter.vegetarian => recipe.isVegetarian,
      DietaryFilter.nonVegetarian => !recipe.isVegetarian,
    };
  }

  static bool matchesRegion(Recipe recipe, String? region) {
    if (region == null || region.isEmpty) return true;
    return recipe.region.toLowerCase() == region.toLowerCase();
  }

  /// Case-insensitive multi-word search across the fields that help someone
  /// find a dish they half-remember.
  static bool matchesQuery(Recipe recipe, String query) {
    final normalised = query.trim().toLowerCase();
    if (normalised.isEmpty) return true;
    final tokens = normalised.split(RegExp(r'\s+'));
    final haystack = <String>[
      recipe.name,
      recipe.description,
      recipe.region,
      SampleCategories.labelFor(recipe.category),
      recipe.culturalOrigin,
      ...recipe.ingredients,
    ].join(' ').toLowerCase();
    return tokens.every(haystack.contains);
  }

  /// Applies search, category, region, dietary filters and sorting.
  static List<Recipe> filter({
    required List<Recipe> recipes,
    String query = '',
    String? categoryId,
    String? region,
    DietaryFilter dietary = DietaryFilter.all,
    RecipeSortOption sort = RecipeSortOption.featured,
  }) {
    final result = recipes.where((recipe) {
      return matchesQuery(recipe, query) &&
          matchesCategory(recipe, categoryId) &&
          matchesRegion(recipe, region) &&
          matchesDietary(recipe, dietary);
    }).toList();
    return sortRecipes(result, sort);
  }

  static List<Recipe> sortRecipes(
    List<Recipe> recipes,
    RecipeSortOption sort,
  ) {
    final list = List<Recipe>.of(recipes);
    switch (sort) {
      case RecipeSortOption.featured:
        list.sort((a, b) {
          final featuredCompare =
              (b.isFeatured ? 1 : 0).compareTo(a.isFeatured ? 1 : 0);
          if (featuredCompare != 0) return featuredCompare;
          final popularCompare =
              (b.isPopular ? 1 : 0).compareTo(a.isPopular ? 1 : 0);
          if (popularCompare != 0) return popularCompare;
          return a.name.compareTo(b.name);
        });
      case RecipeSortOption.nameAZ:
        list.sort((a, b) => a.name.compareTo(b.name));
      case RecipeSortOption.nameZA:
        list.sort((a, b) => b.name.compareTo(a.name));
      case RecipeSortOption.quickest:
        list.sort((a, b) {
          final timeCompare = a.totalTimeMinutes.compareTo(b.totalTimeMinutes);
          return timeCompare != 0 ? timeCompare : a.name.compareTo(b.name);
        });
      case RecipeSortOption.newest:
        list.sort((a, b) {
          final dateCompare = b.createdAt.compareTo(a.createdAt);
          return dateCompare != 0 ? dateCompare : a.name.compareTo(b.name);
        });
    }
    return list;
  }

  /// Distinct regions present in the collection, sorted alphabetically.
  static List<String> regions(List<Recipe> recipes) {
    final set = <String>{for (final recipe in recipes) recipe.region};
    final list = set.toList()..sort();
    return list;
  }
}
