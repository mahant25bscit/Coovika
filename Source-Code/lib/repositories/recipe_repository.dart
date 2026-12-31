import '../data/data_sources/local/recipe_local_data_source.dart';
import '../data/data_sources/local/shared_preferences_recipe_data_source.dart';
import '../data/recipe_seed_data.dart';
import '../model/recipe.dart';
import '../model/recipe_category.dart';
import '../model/recipe_region.dart';

/// Provides recipe content to UI layers while keeping storage details local.
class RecipeRepository {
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
