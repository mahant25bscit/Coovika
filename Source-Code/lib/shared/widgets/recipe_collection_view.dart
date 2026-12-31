import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';
import '../../core/constants/app_strings.dart';
import '../../model/recipe.dart';
import 'recipe_card.dart';

/// Switchable, reusable list and grid collection of recipe cards.
class RecipeCollectionView extends StatelessWidget {
  const RecipeCollectionView({
    super.key,
    required this.recipes,
    required this.layout,
    required this.onLayoutChanged,
    required this.favoriteRecipeIds,
    required this.onFavoriteChanged,
    this.onRecipeTap,
    this.imageForRecipe,
  });

  final List<Recipe> recipes;
  final RecipeCardLayout layout;
  final ValueChanged<RecipeCardLayout> onLayoutChanged;
  final Set<String> favoriteRecipeIds;
  final void Function(Recipe recipe, bool isFavorite) onFavoriteChanged;
  final ValueChanged<Recipe>? onRecipeTap;
  final ImageProvider<Object>? Function(Recipe recipe)? imageForRecipe;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            Text(
              '${recipes.length} recipes',
              style: Theme.of(context).textTheme.labelLarge
                  ?.copyWith(color: colors.onSurfaceVariant),
            ),
            const Spacer(),
            SegmentedButton<RecipeCardLayout>(
              segments: const <ButtonSegment<RecipeCardLayout>>[
                ButtonSegment<RecipeCardLayout>(
                  value: RecipeCardLayout.list,
                  icon: Icon(Icons.view_list_outlined),
                  label: Text(AppStrings.recipeCollectionList),
                ),
                ButtonSegment<RecipeCardLayout>(
                  value: RecipeCardLayout.grid,
                  icon: Icon(Icons.grid_view_outlined),
                  label: Text(AppStrings.recipeCollectionGrid),
                ),
              ],
              selected: <RecipeCardLayout>{layout},
              showSelectedIcon: false,
              onSelectionChanged: (Set<RecipeCardLayout> selection) {
                onLayoutChanged(selection.first);
              },
            ),
          ],
        ),
        const SizedBox(height: AppConstants.spacingSm),
        if (layout == RecipeCardLayout.list)
          for (final Recipe recipe in recipes) _card(recipe)
        else
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: recipes.length,
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 230,
              mainAxisExtent: 292,
              crossAxisSpacing: AppConstants.spacingSm,
              mainAxisSpacing: AppConstants.spacingSm,
            ),
            itemBuilder: (BuildContext context, int index) =>
                _card(recipes[index]),
          ),
      ],
    );
  }

  Widget _card(Recipe recipe) {
    return RecipeCard(
      recipe: recipe,
      layout: layout,
      isFavorite: favoriteRecipeIds.contains(recipe.id),
      image: imageForRecipe?.call(recipe),
      onFavoriteChanged: (bool isFavorite) =>
          onFavoriteChanged(recipe, isFavorite),
      onTap: onRecipeTap == null ? null : () => onRecipeTap!(recipe),
    );
  }
}
