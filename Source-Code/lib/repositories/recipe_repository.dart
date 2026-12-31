import '../data/data_sources/local/recipe_local_data_source.dart';
import '../data/data_sources/local/shared_preferences_recipe_data_source.dart';
import '../data/recipe_seed_data.dart';
import '../model/recipe.dart';
import '../model/recipe_category.dart';
import '../model/recipe_region.dart';

/// Provides recipe content to UI layers while keeping storage details local.
class RecipeRepository {
  static const int maxRecentSearches = 6;

  RecipeRepository({RecipeLocalDataSource? localDataSource})
    : _localDataSource = localDataSource ?? SharedPreferencesRecipeDataSource();

  final RecipeLocalDataSource _localDataSource;

  Future<List<Recipe>> getRecipes() async {
    final List<Recipe>? stored = await _localDataSource.readRecipes();
    if (stored != null) return List<Recipe>.unmodifiable(stored);

    await _localDataSource.writeRecipes(RecipeSeedData.recipes);
    return List<Recipe>.unmodifiable(RecipeSeedData.recipes);
  }

  Future<void> saveRecipes(List<Recipe> recipes) {
    return _localDataSource.writeRecipes(recipes);
  }

  Future<RecipeCatalog> getCatalog() async {
    final List<Recipe> recipes = await getRecipes();
    final Set<String> validRecipeIds = recipes
        .map((Recipe recipe) => recipe.id)
        .toSet();
    final Set<String> favoriteIds = <String>{
      ...await _localDataSource.readFavoriteRecipeIds(),
    };
    favoriteIds.removeWhere((String id) => !validRecipeIds.contains(id));
    return RecipeCatalog(
      recipes: recipes,
      favoriteRecipeIds: Set<String>.unmodifiable(favoriteIds),
    );
  }

  Future<void> setFavorite(String recipeId, bool isFavorite) async {
    final List<Recipe> recipes = await getRecipes();
    if (!recipes.any((Recipe recipe) => recipe.id == recipeId)) {
      throw ArgumentError.value(recipeId, 'recipeId', 'Recipe does not exist.');
    }

    final Set<String> favoriteIds = <String>{
      ...await _localDataSource.readFavoriteRecipeIds(),
    };
    if (isFavorite) {
      favoriteIds.add(recipeId);
    } else {
      favoriteIds.remove(recipeId);
    }
    await _localDataSource.writeFavoriteRecipeIds(favoriteIds);
  }

  Future<List<String>> getRecentSearches() {
    return _localDataSource.readRecentSearches();
  }

  Future<void> addRecentSearch(String query) async {
    final String normalized = query.trim();
    if (normalized.isEmpty) return;
    final List<String> existing = await _localDataSource.readRecentSearches();
    final List<String> updated = <String>[
      normalized,
      ...existing.where(
        (String entry) => entry.toLowerCase() != normalized.toLowerCase(),
      ),
    ].take(maxRecentSearches).toList(growable: false);
    await _localDataSource.writeRecentSearches(updated);
  }

  Future<void> clearRecentSearches() {
    return _localDataSource.writeRecentSearches(const <String>[]);
  }

  Future<List<RecipeCategory>> getCategories() async {
    final List<Recipe> recipes = await getRecipes();
    final Map<String, RecipeCategory> categories = <String, RecipeCategory>{};
    for (final Recipe recipe in recipes) {
      categories.putIfAbsent(recipe.category.id, () => recipe.category);
    }
    return List<RecipeCategory>.unmodifiable(categories.values);
  }

  Future<List<RecipeRegion>> getRegions() async {
    final List<Recipe> recipes = await getRecipes();
    final Map<String, RecipeRegion> regions = <String, RecipeRegion>{};
    for (final Recipe recipe in recipes) {
      regions.putIfAbsent(recipe.region.id, () => recipe.region);
    }
    return List<RecipeRegion>.unmodifiable(regions.values);
  }
}

class RecipeCatalog {
  const RecipeCatalog({required this.recipes, required this.favoriteRecipeIds});

  final List<Recipe> recipes;
  final Set<String> favoriteRecipeIds;
}
