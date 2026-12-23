import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';
import '../../services/cookiva_scope.dart';
import '../../widgets/clear_favourites_dialog.dart';
import '../../widgets/empty_state_view.dart';
import '../../widgets/recipe_card.dart';
import '../recipes/recipe_details_screen.dart';

/// Favourites tab: saved recipes persisted offline, with one-tap removal and a
/// helpful empty state.
class FavouritesScreen extends StatelessWidget {
  const FavouritesScreen({super.key, required this.onExplore});

  final VoidCallback onExplore;

  Future<void> _clearAll(BuildContext context) async {
    final state = CookivaScope.read(context);
    final confirmed = await showClearFavouritesDialog(
      context,
      count: state.favouriteRecipes.length,
    );
    if (confirmed) {
      await state.clearFavourites();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final state = CookivaScope.of(context);
    final favourites = state.favouriteRecipes;

    return SafeArea(
      bottom: false,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final sideInset = constraints.maxWidth > AppConstants.maxContentWidth
              ? (constraints.maxWidth - AppConstants.maxContentWidth) / 2
              : 0.0;
          final horizontalPadding =
              (constraints.maxWidth < 400 ? 16.0 : 20.0) + sideInset;

          return CustomScrollView(
            key: const PageStorageKey<String>('favourites_scroll'),
            slivers: <Widget>[
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    horizontalPadding,
                    16,
                    horizontalPadding,
                    8,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              'Favourites',
                              key: const Key('favourites_title'),
                              style: theme.textTheme.headlineMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              favourites.isEmpty
                                  ? 'Your saved recipes will appear here'
                                  : '${favourites.length} saved ${favourites.length == 1 ? 'recipe' : 'recipes'} kept on this device',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (favourites.isNotEmpty) ...<Widget>[
                        const SizedBox(width: 8),
                        TextButton.icon(
                          key: const Key('favourites_clear_all'),
                          onPressed: () => _clearAll(context),
                          icon: const Icon(Icons.delete_sweep_outlined, size: 18),
                          label: const Text('Clear all'),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              if (favourites.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: EmptyStateView(
                    icon: Icons.favorite_border_rounded,
                    title: 'No favourites yet',
                    message:
                        'Tap the heart on any recipe to save it here for quick access — even when you are offline.',
                    actionLabel: 'Explore recipes',
                    onAction: onExplore,
                  ),
                )
              else
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    horizontalPadding,
                    8,
                    horizontalPadding,
                    28,
                  ),
                  sliver: SliverGrid(
                    gridDelegate:
                        const SliverGridDelegateWithMaxCrossAxisExtent(
                      maxCrossAxisExtent: 250,
                      mainAxisExtent: 224,
                      crossAxisSpacing: 14,
                      mainAxisSpacing: 14,
                    ),
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final recipe = favourites[index];
                        return RecipeCard(
                          key: ValueKey<String>(
                            'favourite_recipe_${recipe.id}',
                          ),
                          recipe: recipe,
                          isFavourite: true,
                          onToggleFavourite: () =>
                              state.toggleFavourite(recipe.id),
                          onTap: () => openRecipeDetails(context, recipe),
                        );
                      },
                      childCount: favourites.length,
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
