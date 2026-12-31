import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/constants/app_strings.dart';
import '../../../model/recipe.dart';
import '../../../repositories/recipe_repository.dart';
import '../../../shared/widgets/coovika_components.dart';
import '../../../shared/widgets/recipe_card.dart';
import '../../../shared/widgets/recipe_collection_view.dart';

/// Offline recipe browser backed by the local recipe repository.
class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key, this.repository, this.isActive = true});

  final RecipeRepository? repository;
  final bool isActive;

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  late final RecipeRepository _repository;
  late Future<RecipeCatalog> _catalogFuture;
  Set<String> _favoriteRecipeIds = <String>{};
  String _searchQuery = '';
  String _selectedCategory = AppStrings.homeCategoryAll;
  RecipeCardLayout _layout = RecipeCardLayout.list;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? RecipeRepository();
    _catalogFuture = _loadCatalog();
  }

  @override
  void didUpdateWidget(covariant ExploreScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isActive && !oldWidget.isActive) {
      _catalogFuture = _loadCatalog();
    }
  }

  void _reload() {
    setState(() {
      _catalogFuture = _loadCatalog();
    });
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

  List<Recipe> _filter(List<Recipe> recipes) {
    final String query = _searchQuery.trim().toLowerCase();
    return recipes.where((Recipe recipe) {
      final bool categoryMatches =
          _selectedCategory == AppStrings.homeCategoryAll ||
          recipe.category.name == _selectedCategory;
      final bool queryMatches =
          query.isEmpty ||
          <String>[
            recipe.name,
            recipe.description,
            recipe.category.name,
            recipe.region.name,
            recipe.culturalStory.title,
            ...recipe.ingredients.map((ingredient) => ingredient.name),
          ].any((String value) => value.toLowerCase().contains(query));
      return categoryMatches && queryMatches;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.exploreTitle)),
      body: FutureBuilder<RecipeCatalog>(
        future: _catalogFuture,
        builder: (BuildContext context, AsyncSnapshot<RecipeCatalog> snapshot) {
          if (snapshot.hasError) {
            return CoovikaErrorState(
              message: 'Local recipes could not be loaded: ${snapshot.error}',
              onRetry: _reload,
            );
          }
          if (snapshot.connectionState != ConnectionState.done) {
            return const CoovikaLoadingIndicator(
              message: AppStrings.exploreLoading,
            );
          }

          final RecipeCatalog? catalog = snapshot.data;
          if (catalog == null) {
            return const CoovikaErrorState(
              message: 'The local recipe repository returned no data.',
            );
          }
          if (catalog.recipes.isEmpty) {
            return const CoovikaEmptyState(
              icon: Icons.menu_book_outlined,
              title: AppStrings.exploreEmptyTitle,
              message: AppStrings.exploreEmptySubtitle,
            );
          }

          return _buildRecipeList(catalog);
        },
      ),
    );
  }

  Widget _buildRecipeList(RecipeCatalog catalog) {
    final List<Recipe> recipes = _filter(catalog.recipes);
    final List<String> categories = <String>[
      AppStrings.homeCategoryAll,
      ...<String>{
        for (final Recipe recipe in catalog.recipes) recipe.category.name,
      },
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppConstants.spacingMd,
        AppConstants.spacingMd,
        AppConstants.spacingMd,
        AppConstants.spacing2Xl,
      ),
      children: <Widget>[
        CoovikaSearchField(
          hintText: AppStrings.exploreSearchHint,
          onChanged: (String value) {
            setState(() => _searchQuery = value);
          },
        ),
        const SizedBox(height: AppConstants.spacingMd),
        SizedBox(
          height: 44,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: categories.length,
            separatorBuilder: (BuildContext context, int index) =>
                const SizedBox(width: AppConstants.spacingSm),
            itemBuilder: (BuildContext context, int index) {
              final String category = categories[index];
              return CoovikaCategoryChip(
                label: category,
                selected: category == _selectedCategory,
                onSelected: (_) {
                  setState(() => _selectedCategory = category);
                },
              );
            },
          ),
        ),
        const SizedBox(height: AppConstants.spacingMd),
        if (recipes.isEmpty)
          const SizedBox(
            height: 320,
            child: CoovikaEmptyState(
              icon: Icons.search_off,
              title: AppStrings.exploreNoResultsTitle,
              message: AppStrings.exploreNoResultsSubtitle,
            ),
          )
        else
          RecipeCollectionView(
            recipes: recipes,
            layout: _layout,
            onLayoutChanged: (RecipeCardLayout layout) {
              setState(() => _layout = layout);
            },
            favoriteRecipeIds: _favoriteRecipeIds,
            onFavoriteChanged: _changeFavorite,
          ),
      ],
    );
  }
}
