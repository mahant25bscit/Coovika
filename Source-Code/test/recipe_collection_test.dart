import 'package:coovika/core/constants/app_strings.dart';
import 'package:coovika/data/recipe_seed_data.dart';
import 'package:coovika/model/recipe.dart';
import 'package:coovika/shared/widgets/coovika_components.dart';
import 'package:coovika/shared/widgets/recipe_card.dart';
import 'package:coovika/shared/widgets/recipe_collection_view.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('Recipe collection switches layouts and toggles favorites', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: _CollectionHarness(recipes: RecipeSeedData.recipes),
      ),
    );

    expect(
      find.byType(RecipeCard),
      findsNWidgets(RecipeSeedData.recipes.length),
    );
    expect(
      find.byType(CoovikaImageContainer),
      findsNWidgets(RecipeSeedData.recipes.length),
    );
    expect(find.text('35 min'), findsWidgets);

    await tester.tap(find.byTooltip(AppStrings.recipeCardSave).first);
    await tester.pumpAndSettle();
    expect(find.byTooltip(AppStrings.recipeCardUnsave), findsOneWidget);

    await tester.tap(find.text(AppStrings.recipeCollectionGrid));
    await tester.pumpAndSettle();
    expect(find.byType(GridView), findsOneWidget);

    await tester.tap(find.text(AppStrings.recipeCollectionList));
    await tester.pumpAndSettle();
    expect(find.byType(GridView), findsNothing);
  });
}

class _CollectionHarness extends StatefulWidget {
  const _CollectionHarness({required this.recipes});

  final List<Recipe> recipes;

  @override
  State<_CollectionHarness> createState() => _CollectionHarnessState();
}

class _CollectionHarnessState extends State<_CollectionHarness> {
  RecipeCardLayout _layout = RecipeCardLayout.list;
  final Set<String> _favoriteIds = <String>{};

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          RecipeCollectionView(
            recipes: widget.recipes,
            layout: _layout,
            onLayoutChanged: (RecipeCardLayout layout) {
              setState(() => _layout = layout);
            },
            favoriteRecipeIds: _favoriteIds,
            onFavoriteChanged: (Recipe recipe, bool isFavorite) {
              setState(() {
                if (isFavorite) {
                  _favoriteIds.add(recipe.id);
                } else {
                  _favoriteIds.remove(recipe.id);
                }
              });
            },
          ),
        ],
      ),
    );
  }
}
