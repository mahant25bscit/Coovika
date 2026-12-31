import 'package:coovika/data/data_sources/local/shared_preferences_recipe_data_source.dart';
import 'package:coovika/data/recipe_seed_data.dart';
import 'package:coovika/model/recipe.dart';
import 'package:coovika/repositories/recipe_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  test('recipe models round-trip ingredients, steps and cultural stories', () {
    final Recipe original = RecipeSeedData.recipes.first;
    final Recipe decoded = Recipe.fromJson(original.toJson());

    expect(decoded.id, original.id);
    expect(decoded.category.name, original.category.name);
    expect(decoded.region.name, original.region.name);
    expect(decoded.cookingTimeMinutes, original.cookingTimeMinutes);
    expect(decoded.ingredients.first.name, original.ingredients.first.name);
    expect(decoded.steps.first.instruction, original.steps.first.instruction);
    expect(decoded.culturalStory.title, original.culturalStory.title);
  });

  test('older stored recipes receive the default cooking time', () {
    final Map<String, Object?> legacyRecipe =
        RecipeSeedData.recipes.first.toJson()
          ..remove('preparationTimeMinutes')
          ..remove('cookingTimeMinutes')
          ..remove('servings');

    final Recipe decoded = Recipe.fromJson(legacyRecipe);

    expect(decoded.preparationTimeMinutes, 15);
    expect(decoded.cookingTimeMinutes, 30);
    expect(decoded.servings, 4);
  });

  test('repository seeds local data once and reads it offline', () async {
    final RecipeRepository repository = RecipeRepository();

    final List<Recipe> seeded = await repository.getRecipes();
    final List<Recipe> stored = await RecipeRepository().getRecipes();

    expect(seeded, hasLength(RecipeSeedData.recipes.length));
    expect(stored.map((Recipe recipe) => recipe.id), seeded.map((r) => r.id));
    expect(await repository.getCategories(), isNotEmpty);
    expect(await repository.getRegions(), isNotEmpty);
  });

  test('an intentionally empty local collection stays empty', () async {
    final RecipeRepository repository = RecipeRepository();
    await repository.saveRecipes(<Recipe>[]);

    expect(await repository.getRecipes(), isEmpty);
  });

  test(
    'favorite recipe IDs are stored and returned in the local catalog',
    () async {
      final RecipeRepository repository = RecipeRepository();
      final String recipeId = (await repository.getRecipes()).first.id;

      await repository.setFavorite(recipeId, true);
      expect(
        (await repository.getCatalog()).favoriteRecipeIds,
        contains(recipeId),
      );
      await repository.setFavorite(recipeId, false);
      expect(
        (await repository.getCatalog()).favoriteRecipeIds,
        isNot(contains(recipeId)),
      );
    },
  );

  test('recent searches deduplicate, limit, and clear locally', () async {
    final RecipeRepository repository = RecipeRepository();

    await repository.addRecentSearch(' pepper ');
    await repository.addRecentSearch('coffee');
    await repository.addRecentSearch('PEPPER');

    expect(await repository.getRecentSearches(), <String>['PEPPER', 'coffee']);

    await repository.clearRecentSearches();
    expect(await repository.getRecentSearches(), isEmpty);
  });

  test('repository reports malformed local recipe data', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      SharedPreferencesRecipeDataSource.storageKey: '{not valid json',
    });

    await expectLater(RecipeRepository().getRecipes(), throwsFormatException);
  });
}
