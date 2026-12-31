import 'package:coovika/core/constants/app_strings.dart';
import 'package:coovika/data/recipe_seed_data.dart';
import 'package:coovika/features/recipe_details/screens/recipe_details_screen.dart';
import 'package:coovika/repositories/recipe_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('Recipe details scale servings and guide cooking steps', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final RecipeRepository repository = RecipeRepository();
    final recipe = RecipeSeedData.recipes.first;

    await tester.pumpWidget(
      MaterialApp(
        home: RecipeDetailsScreen(
          recipe: recipe,
          repository: repository,
          isFavorite: false,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text(recipe.name), findsOneWidget);
    expect(find.text('500 g'), findsOneWidget);

    await tester.tap(find.byTooltip('Increase servings'));
    await tester.pumpAndSettle();
    expect(find.text('625 g'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text(AppStrings.recipeSampleStoryNotice),
      240,
    );
    expect(find.text(AppStrings.recipeSampleStoryNotice), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text(AppStrings.recipeCookingMode),
      240,
    );
    await tester.tap(find.text(AppStrings.recipeCookingMode));
    await tester.pumpAndSettle();
    expect(find.text(recipe.steps.first.instruction), findsOneWidget);

    await tester.tap(find.text(AppStrings.recipeStepNext));
    await tester.pumpAndSettle();
    expect(find.text(recipe.steps[1].instruction), findsOneWidget);
  });

  testWidgets('Recipe details save action persists the favorite', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final RecipeRepository repository = RecipeRepository();
    final recipe = RecipeSeedData.recipes.first;

    await tester.pumpWidget(
      MaterialApp(
        home: RecipeDetailsScreen(
          recipe: recipe,
          repository: repository,
          isFavorite: false,
        ),
      ),
    );

    await tester.tap(find.byTooltip(AppStrings.recipeCardSave));
    await tester.pumpAndSettle();

    expect(
      (await repository.getCatalog()).favoriteRecipeIds,
      contains(recipe.id),
    );
    expect(find.byTooltip(AppStrings.recipeCardUnsave), findsOneWidget);
  });

  testWidgets('Serving adjustment scales Unicode fractions', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final recipe = RecipeSeedData.recipes.firstWhere(
      (recipe) => recipe.id == 'kumbakonam-degree-coffee',
    );

    await tester.pumpWidget(
      MaterialApp(
        home: RecipeDetailsScreen(
          recipe: recipe,
          repository: RecipeRepository(),
          isFavorite: false,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('½ cup'), findsOneWidget);
    await tester.tap(find.byTooltip('Increase servings'));
    await tester.pumpAndSettle();
    expect(find.text('0.63 cup'), findsOneWidget);
  });
}
