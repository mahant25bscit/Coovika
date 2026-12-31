import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/constants/app_strings.dart';
import '../../../features/recipe_details/screens/recipe_details_screen.dart';
import '../../../model/ingredient.dart';
import '../../../model/recipe.dart';
import '../../../model/recipe_region.dart';
import '../../../repositories/recipe_repository.dart';
import '../../../shared/widgets/coovika_components.dart';
import '../../../shared/widgets/recipe_card.dart';
import '../../../shared/widgets/recipe_visuals.dart';
import '../../../themes/app_decorations.dart';

/// Recipe discovery landing page backed by the local recipe repository.
class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.onExplore,
    this.repository,
    this.isActive = true,
  });

  final VoidCallback onExplore;
  final RecipeRepository? repository;
  final bool isActive;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final RecipeRepository _repository;
  late Future<RecipeCatalog> _catalogFuture;
  Set<String> _favoriteRecipeIds = <String>{};
  String _selectedCategory = AppStrings.homeCategoryAll;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? RecipeRepository();
    _catalogFuture = _loadCatalog();
  }

  @override
  void didUpdateWidget(covariant HomeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isActive && !oldWidget.isActive) {
      _catalogFuture = _loadCatalog();
    }
  }

  void _reloadRecipes() {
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
    if (mounted) _reloadRecipes();
  }

  List<Recipe> _filterRecipes(List<Recipe> available) {
    final String query = _searchQuery.trim().toLowerCase();
    return available.where((Recipe recipe) {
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
            ...recipe.ingredients.map(
              (Ingredient ingredient) => ingredient.name,
            ),
          ].any((String value) => value.toLowerCase().contains(query));
      return categoryMatches && queryMatches;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<RecipeCatalog>(
      future: _catalogFuture,
      builder: (BuildContext context, AsyncSnapshot<RecipeCatalog> snapshot) {
        if (snapshot.hasError) {
          return Scaffold(
            body: SafeArea(
              child: CoovikaErrorState(
                message:
                    'Your local recipes could not be loaded: ${snapshot.error}',
                onRetry: _reloadRecipes,
              ),
            ),
          );
        }
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: SafeArea(
              child: CoovikaLoadingIndicator(message: AppStrings.homeLoading),
            ),
          );
        }

        final RecipeCatalog? catalog = snapshot.data;
        if (catalog == null) {
          return const Scaffold(
            body: SafeArea(
              child: CoovikaErrorState(
                message: 'The local recipe repository returned no data.',
              ),
            ),
          );
        }
        if (catalog.recipes.isEmpty) {
          return Scaffold(
            body: SafeArea(
              child: CoovikaEmptyState(
                icon: Icons.menu_book_outlined,
                title: AppStrings.homeEmptyTitle,
                message: AppStrings.homeEmptySubtitle,
                actionLabel: AppStrings.homeExploreCta,
                onAction: widget.onExplore,
              ),
            ),
          );
        }

        return _buildDashboard(context, catalog.recipes);
      },
    );
  }

  Widget _buildDashboard(BuildContext context, List<Recipe> available) {
    final List<Recipe> recipes = _filterRecipes(available);
    final List<Recipe> featured = recipes
        .where((Recipe recipe) => recipe.isFeatured)
        .toList();
    final List<Recipe> popular = recipes
        .where((Recipe recipe) => recipe.isPopular)
        .toList();
    final List<Recipe> recent = recipes
        .where((Recipe recipe) => recipe.isRecent)
        .toList();
    final List<String> categories = <String>[
      AppStrings.homeCategoryAll,
      ...<String>{for (final Recipe recipe in available) recipe.category.name},
    ];

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppConstants.spacingMd,
            AppConstants.spacingMd,
            AppConstants.spacingMd,
            AppConstants.spacing2Xl,
          ),
          children: <Widget>[
            _WelcomeHeader(onExplore: widget.onExplore),
            const SizedBox(height: AppConstants.spacingLg),
            CoovikaSearchField(
              hintText: AppStrings.homeSearchHint,
              onChanged: (String value) {
                setState(() => _searchQuery = value);
              },
            ),
            const SizedBox(height: AppConstants.spacingLg),
            CoovikaSectionHeader(title: AppStrings.homePopularCategoriesTitle),
            const SizedBox(height: AppConstants.spacingSm),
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
            if (recipes.isEmpty) ...<Widget>[
              const SizedBox(height: AppConstants.spacingLg),
              SizedBox(
                height: 300,
                child: const CoovikaEmptyState(
                  icon: Icons.search_off,
                  title: AppStrings.homeNoRecipesTitle,
                  message: AppStrings.homeNoRecipesSubtitle,
                ),
              ),
            ] else ...<Widget>[
              if (featured.isNotEmpty) ...<Widget>[
                const SizedBox(height: AppConstants.spacingLg),
                _HomeSectionHeader(
                  title: AppStrings.homeFeaturedTitle,
                  onExplore: widget.onExplore,
                ),
                const SizedBox(height: AppConstants.spacingSm),
                SizedBox(
                  height: 300,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: featured.length,
                    separatorBuilder: (BuildContext context, int index) =>
                        const SizedBox(width: AppConstants.spacingSm),
                    itemBuilder: (BuildContext context, int index) {
                      return SizedBox(
                        width: 220,
                        child: RecipeCard(
                          recipe: featured[index],
                          layout: RecipeCardLayout.grid,
                          isFavorite: _favoriteRecipeIds.contains(
                            featured[index].id,
                          ),
                          onFavoriteChanged: (bool isFavorite) {
                            _changeFavorite(featured[index], isFavorite);
                          },
                          onTap: () => _openRecipe(featured[index]),
                        ),
                      );
                    },
                  ),
                ),
              ],
              if (popular.isNotEmpty) ...<Widget>[
                const SizedBox(height: AppConstants.spacingLg),
                _HomeSectionHeader(
                  title: AppStrings.homePopularRecipesTitle,
                  onExplore: widget.onExplore,
                ),
                const SizedBox(height: AppConstants.spacingXs),
                for (final Recipe recipe in popular)
                  _recipeCard(recipe, () => _openRecipe(recipe)),
              ],
              const SizedBox(height: AppConstants.spacingLg),
              _HomeSectionHeader(
                title: AppStrings.homeRegionalDiscoveryTitle,
                onExplore: widget.onExplore,
              ),
              const SizedBox(height: AppConstants.spacingSm),
              SizedBox(
                height: 142,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _uniqueRegions(available).length,
                  separatorBuilder: (BuildContext context, int index) =>
                      const SizedBox(width: AppConstants.spacingSm),
                  itemBuilder: (BuildContext context, int index) {
                    return _RegionCard(
                      region: _uniqueRegions(available)[index],
                      onTap: widget.onExplore,
                    );
                  },
                ),
              ),
              if (recent.isNotEmpty) ...<Widget>[
                const SizedBox(height: AppConstants.spacingLg),
                _HomeSectionHeader(
                  title: AppStrings.homeRecentlyAddedTitle,
                  onExplore: widget.onExplore,
                ),
                const SizedBox(height: AppConstants.spacingXs),
                for (final Recipe recipe in recent)
                  _recipeCard(recipe, () => _openRecipe(recipe)),
              ],
            ],
          ],
        ),
      ),
    );
  }

  Widget _recipeCard(Recipe recipe, VoidCallback onTap) {
    return RecipeCard(
      recipe: recipe,
      layout: RecipeCardLayout.list,
      isFavorite: _favoriteRecipeIds.contains(recipe.id),
      onFavoriteChanged: (bool isFavorite) {
        _changeFavorite(recipe, isFavorite);
      },
      onTap: onTap,
    );
  }

  List<RecipeRegion> _uniqueRegions(List<Recipe> recipes) {
    final Map<String, RecipeRegion> regions = <String, RecipeRegion>{};
    for (final Recipe recipe in recipes) {
      regions.putIfAbsent(recipe.region.id, () => recipe.region);
    }
    return regions.values.toList(growable: false);
  }
}

class _WelcomeHeader extends StatelessWidget {
  const _WelcomeHeader({required this.onExplore});

  final VoidCallback onExplore;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final TextTheme text = Theme.of(context).textTheme;

    return Row(
      children: <Widget>[
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                AppStrings.homeWelcomeTitle,
                style: text.headlineSmall?.copyWith(
                  color: colors.primary,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: AppConstants.spacingXs),
              Text(
                AppStrings.homeWelcomeSubtitle,
                style: text.bodyMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: AppConstants.spacingSm),
        Material(
          color: colors.primaryContainer,
          shape: const CircleBorder(),
          child: IconButton(
            tooltip: AppStrings.homeExploreTooltip,
            onPressed: onExplore,
            icon: Icon(
              Icons.explore_outlined,
              color: colors.onPrimaryContainer,
            ),
          ),
        ),
      ],
    );
  }
}

class _HomeSectionHeader extends StatelessWidget {
  const _HomeSectionHeader({required this.title, required this.onExplore});

  final String title;
  final VoidCallback onExplore;

  @override
  Widget build(BuildContext context) {
    return CoovikaSectionHeader(
      title: title,
      actionLabel: AppStrings.homeSeeAll,
      onAction: onExplore,
    );
  }
}

class _RegionCard extends StatelessWidget {
  const _RegionCard({required this.region, required this.onTap});

  final RecipeRegion region;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final TextTheme text = Theme.of(context).textTheme;

    return SizedBox(
      width: 196,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(AppConstants.radiusLarge),
          onTap: onTap,
          child: Ink(
            padding: const EdgeInsets.all(AppConstants.spacingMd),
            decoration: AppDecorations.outlinedSurface(context),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Icon(
                  RecipeVisuals.iconForRegion(region),
                  color: colors.primary,
                  size: 26,
                ),
                const Spacer(),
                Text(
                  region.name,
                  style: text.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  region.description,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
