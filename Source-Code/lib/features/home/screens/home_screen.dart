import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/constants/app_strings.dart';
import '../../../model/ingredient.dart';
import '../../../model/recipe.dart';
import '../../../model/recipe_region.dart';
import '../../../repositories/recipe_repository.dart';
import '../../../shared/widgets/coovika_components.dart';
import '../../../shared/widgets/recipe_visuals.dart';
import '../../../themes/app_decorations.dart';

/// Recipe discovery landing page backed by the local recipe repository.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.onExplore, this.repository});

  final VoidCallback onExplore;
  final RecipeRepository? repository;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final RecipeRepository _repository;
  late Future<List<Recipe>> _recipesFuture;
  String _selectedCategory = AppStrings.homeCategoryAll;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? RecipeRepository();
    _recipesFuture = _repository.getRecipes();
  }

  void _reloadRecipes() {
    setState(() {
      _recipesFuture = _repository.getRecipes();
    });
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
    return FutureBuilder<List<Recipe>>(
      future: _recipesFuture,
      builder: (BuildContext context, AsyncSnapshot<List<Recipe>> snapshot) {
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

        final List<Recipe>? available = snapshot.data;
        if (available == null) {
          return const Scaffold(
            body: SafeArea(
              child: CoovikaErrorState(
                message: 'The local recipe repository returned no data.',
              ),
            ),
          );
        }
        if (available.isEmpty) {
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

        return _buildDashboard(context, available);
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
                  height: 266,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: featured.length,
                    separatorBuilder: (BuildContext context, int index) =>
                        const SizedBox(width: AppConstants.spacingSm),
                    itemBuilder: (BuildContext context, int index) {
                      return SizedBox(
                        width: 292,
                        child: _FeaturedRecipeCard(
                          recipe: featured[index],
                          onTap: widget.onExplore,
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
                  _recipeCard(recipe, widget.onExplore),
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
                  _recipeCard(recipe, widget.onExplore),
              ],
            ],
          ],
        ),
      ),
    );
  }

  Widget _recipeCard(Recipe recipe, VoidCallback onTap) {
    return CoovikaRecipeCard(
      title: recipe.name,
      subtitle: '${recipe.region.name} · ${recipe.description}',
      price: '₹${recipe.priceRupees}',
      rating: recipe.rating.toStringAsFixed(1),
      icon: RecipeVisuals.iconFor(recipe),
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

class _FeaturedRecipeCard extends StatelessWidget {
  const _FeaturedRecipeCard({required this.recipe, required this.onTap});

  final Recipe recipe;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final TextTheme text = Theme.of(context).textTheme;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            SizedBox(
              height: 132,
              child: Stack(
                fit: StackFit.expand,
                children: <Widget>[
                  CoovikaImageContainer(icon: RecipeVisuals.iconFor(recipe)),
                  Positioned(
                    top: AppConstants.spacingSm,
                    left: AppConstants.spacingSm,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppConstants.spacingSm,
                        vertical: AppConstants.spacingXs,
                      ),
                      decoration: BoxDecoration(
                        color: colors.surface,
                        borderRadius: BorderRadius.circular(
                          AppConstants.radiusPill,
                        ),
                      ),
                      child: Text(
                        recipe.region.name,
                        style: text.labelSmall?.copyWith(
                          color: colors.primary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(AppConstants.spacingSm),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    recipe.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: AppConstants.spacingXs),
                  Text(
                    recipe.description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: text.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: AppConstants.spacingXs),
                  Row(
                    children: <Widget>[
                      Text(
                        '₹${recipe.priceRupees}',
                        style: text.titleSmall?.copyWith(
                          color: colors.primary,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const Spacer(),
                      Icon(
                        Icons.star_rounded,
                        size: 18,
                        color: colors.tertiary,
                      ),
                      const SizedBox(width: AppConstants.spacingXs),
                      Text(
                        recipe.rating.toStringAsFixed(1),
                        style: text.labelMedium,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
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
