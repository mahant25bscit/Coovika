import '../../../model/recipe.dart';

abstract interface class RecipeLocalDataSource {
  Future<List<Recipe>?> readRecipes();

  Future<void> writeRecipes(List<Recipe> recipes);

  Future<Set<String>> readFavoriteRecipeIds();

  Future<void> writeFavoriteRecipeIds(Set<String> recipeIds);

  Future<List<String>> readRecentSearches();

  Future<void> writeRecentSearches(List<String> searches);
}
