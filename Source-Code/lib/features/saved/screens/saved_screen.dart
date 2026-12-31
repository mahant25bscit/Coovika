import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/constants/app_strings.dart';
import '../../../features/recipe_details/screens/recipe_details_screen.dart';
import '../../../model/recipe.dart';
import '../../../repositories/recipe_repository.dart';
import '../../../shared/widgets/coovika_components.dart';
import '../../../shared/widgets/recipe_card.dart';
import '../../../shared/widgets/recipe_collection_view.dart';

/// Local collection of recipes the user has saved.
class SavedScreen extends StatefulWidget {
  const SavedScreen({super.key, this.repository, this.isActive = false});

  final RecipeRepository? repository;
  final bool isActive;

  @override
  State<SavedScreen> createState() => _SavedScreenState();
}

class _SavedScreenState extends State<SavedScreen> {
  late final RecipeRepository _repository;
  late Future<RecipeCatalog> _catalogFuture;
  Set<String> _favoriteRecipeIds = <String>{};
  RecipeCardLayout _layout = RecipeCardLayout.list;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? RecipeRepository();
    _catalogFuture = _loadCatalog();
  }

  @override
  void didUpdateWidget(covariant SavedScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isActive && !oldWidget.isActive) {
      _catalogFuture = _loadCatalog();
    }
  }

  Future<RecipeCatalog> _loadCatalog() async {
    final RecipeCatalog catalog = await _repository.getCatalog();
    _favoriteRecipeIds = <String>{...catalog.favoriteRecipeIds};
    return catalog;
  }

  Future<void> _changeFavorite(Recipe recipe, bool isFavorite) async {
    final bool wasFavorite = _favoriteRecipeIds.contains(recipe.id);
    if (wasFavorite == isFavorite) return;

    setState(() {
      if (isFavorite) {
        _favoriteRecipeIds.add(recipe.id);
      } else {
        _favoriteRecipeIds.remove(recipe.id);
      }
    });

    try {
      await _repository.setFavorite(recipe.id, isFavorite);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        if (wasFavorite) {
          _favoriteRecipeIds.add(recipe.id);
        } else {
          _favoriteRecipeIds.remove(recipe.id);
        }
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not update saved recipes: $error')),
      );
    }
  }

  Future<void> _openRecipe(Recipe recipe) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (BuildContext context) => RecipeDetailsScreen(
          recipe: recipe,
          repository: _repository,
          isFavorite: _favoriteRecipeIds.contains(recipe.id),
        ),
      ),
    );
    if (!mounted) return;
    setState(() {
      _catalogFuture = _loadCatalog();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.savedTitle)),
      body: FutureBuilder<RecipeCatalog>(
        future: _catalogFuture,
        builder: (BuildContext context, AsyncSnapshot<RecipeCatalog> snapshot) {
          if (snapshot.hasError) {
            return CoovikaErrorState(
              message: 'Saved recipes could not be loaded: ${snapshot.error}',
              onRetry: () {
                setState(() {
                  _catalogFuture = _loadCatalog();
                });
              },
            );
          }
          if (snapshot.connectionState != ConnectionState.done) {
            return const CoovikaLoadingIndicator(
              message: AppStrings.savedLoading,
            );
          }

          final RecipeCatalog? catalog = snapshot.data;
          if (catalog == null) {
            return const CoovikaErrorState(
              message: 'The local recipe repository returned no data.',
            );
          }
          final List<Recipe> favorites = catalog.recipes
              .where((Recipe recipe) => _favoriteRecipeIds.contains(recipe.id))
              .toList();
          if (favorites.isEmpty) {
            return const CoovikaEmptyState(
              icon: Icons.bookmark_border,
              title: AppStrings.savedEmptyTitle,
              message: AppStrings.savedEmptySubtitle,
            );
          }

          return ListView(
            padding: const EdgeInsets.all(AppConstants.spacingMd),
            children: <Widget>[
              RecipeCollectionView(
                recipes: favorites,
                layout: _layout,
                onLayoutChanged: (RecipeCardLayout layout) {
                  setState(() => _layout = layout);
                },
                favoriteRecipeIds: _favoriteRecipeIds,
                onFavoriteChanged: _changeFavorite,
                onRecipeTap: _openRecipe,
              ),
            ],
          );
        },
      ),
    );
  }
}
