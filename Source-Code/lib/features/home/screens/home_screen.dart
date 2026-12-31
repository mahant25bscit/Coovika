import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/constants/app_strings.dart';
import '../../../shared/widgets/coovika_components.dart';
import '../../../themes/app_decorations.dart';
import '../data/home_sample_data.dart';

/// Recipe discovery landing page with searchable and filterable sample content.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.onExplore});

  final VoidCallback onExplore;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String _selectedCategory = AppStrings.homeCategoryAll;
  String _searchQuery = '';

  List<HomeRecipe> get _filteredRecipes {
    final String query = _searchQuery.trim().toLowerCase();
    return HomeSampleData.recipes.where((HomeRecipe recipe) {
      final bool categoryMatches =
          _selectedCategory == AppStrings.homeCategoryAll ||
          recipe.category == _selectedCategory;
      final bool queryMatches =
          query.isEmpty ||
          <String>[
            recipe.name,
            recipe.description,
            recipe.category,
            recipe.region,
          ].any((String value) => value.toLowerCase().contains(query));
      return categoryMatches && queryMatches;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final List<HomeRecipe> recipes = _filteredRecipes;
    final List<HomeRecipe> featured = recipes
        .where((HomeRecipe recipe) => recipe.isFeatured)
        .toList();
    final List<HomeRecipe> popular = recipes
        .where((HomeRecipe recipe) => recipe.isPopular)
        .toList();
    final List<HomeRecipe> recent = recipes
        .where((HomeRecipe recipe) => recipe.isRecent)
        .toList();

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
                itemCount: HomeSampleData.categories.length,
                separatorBuilder: (BuildContext context, int index) =>
                    const SizedBox(width: AppConstants.spacingSm),
                itemBuilder: (BuildContext context, int index) {
                  final String category = HomeSampleData.categories[index];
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
                for (final HomeRecipe recipe in popular)
                  CoovikaRecipeCard(
                    title: recipe.name,
                    subtitle: '${recipe.region} · ${recipe.description}',
                    price: recipe.price,
                    rating: recipe.rating,
                    icon: recipe.icon,
                    onTap: widget.onExplore,
                  ),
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
                  itemCount: HomeSampleData.regions.length,
                  separatorBuilder: (BuildContext context, int index) =>
                      const SizedBox(width: AppConstants.spacingSm),
                  itemBuilder: (BuildContext context, int index) {
                    return _RegionCard(
                      region: HomeSampleData.regions[index],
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
                for (final HomeRecipe recipe in recent)
                  CoovikaRecipeCard(
                    title: recipe.name,
                    subtitle: '${recipe.region} · ${recipe.description}',
                    price: recipe.price,
                    rating: recipe.rating,
                    icon: recipe.icon,
                    onTap: widget.onExplore,
                  ),
              ],
            ],
          ],
        ),
      ),
    );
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

  final HomeRecipe recipe;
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
                  CoovikaImageContainer(icon: recipe.icon),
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
                        recipe.region,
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
                        recipe.price,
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
                      Text(recipe.rating, style: text.labelMedium),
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

  final HomeRegion region;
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
                Icon(region.icon, color: colors.primary, size: 26),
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
