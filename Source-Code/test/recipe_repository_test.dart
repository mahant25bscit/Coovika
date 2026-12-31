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
    expect(decoded.ingredients.first.name, original.ingredients.first.name);
    expect(decoded.steps.first.instruction, original.steps.first.instruction);
    expect(decoded.culturalStory.title, original.culturalStory.title);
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

  test('repository reports malformed local recipe data', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      SharedPreferencesRecipeDataSource.storageKey: '{not valid json',
    });

    await expectLater(RecipeRepository().getRecipes(), throwsFormatException);
  });
}
