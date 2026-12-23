import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';
import '../../core/utils/category_icons.dart';
import '../../models/recipe_category.dart';
import '../../services/cookiva_scope.dart';
import '../../widgets/recipe_card.dart';
import '../../widgets/recipe_image.dart';
import '../../widgets/section_header.dart';
import '../heritage/heritage_stories_screen.dart';
import '../planner/meal_planner_screen.dart';
import '../planner/shopping_list_screen.dart';
import '../recipes/recipe_details_screen.dart';

/// Home tab: greeting, interactive search, featured carousel, category and
/// regional shortcuts, popular dishes, recently added recipes and favourites.
class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.onSearch,
    required this.onOpenAllRecipes,
    required this.onOpenCategory,
    required this.onOpenCategories,
    required this.onOpenRegion,
    required this.onOpenFavourites,
  });

  final ValueChanged<String> onSearch;
  final VoidCallback onOpenAllRecipes;
  final ValueChanged<String> onOpenCategory;
  final VoidCallback onOpenCategories;
  final ValueChanged<String> onOpenRegion;
  final VoidCallback onOpenFavourites;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _submitSearch([String? value]) {
    final query = (value ?? _searchController.text).trim();
    FocusManager.instance.primaryFocus?.unfocus();
    _searchController.clear();
    if (query.isEmpty) {
      widget.onOpenAllRecipes();
    } else {
      widget.onSearch(query);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = CookivaScope.of(context);
    final featured = state.featuredRecipes;
    final popular = state.popularRecipes.take(6).toList(growable: false);
    final recent = state.recentlyAddedRecipes;
    final favourites = state.favouriteRecipes;
    final categories = state.categories;
    final regions = state.regions;

    return SafeArea(
      bottom: false,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final horizontalPadding = constraints.maxWidth < 400 ? 16.0 : 20.0;
          return CustomScrollView(
            key: const PageStorageKey<String>('home_scroll'),
            slivers: <Widget>[
              SliverToBoxAdapter(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: AppConstants.maxContentWidth,
                    ),
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        horizontalPadding,
                        16,
                        horizontalPadding,
                        28,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          const _GreetingHeader(),
                          const SizedBox(height: 18),
                          TextField(
                            key: const Key('home_search_field'),
                            controller: _searchController,
                            textInputAction: TextInputAction.search,
                            onSubmitted: _submitSearch,
                            decoration: InputDecoration(
                              hintText:
                                  'Search dishes, regions or ingredients',
                              prefixIcon: const Icon(Icons.search_rounded),
                              suffixIcon: IconButton(
                                tooltip: 'Search recipes',
                                icon: const Icon(Icons.arrow_forward_rounded),
                                onPressed: _submitSearch,
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          Row(
                            key: const Key('home_quick_actions'),
                            children: <Widget>[
                              Expanded(
                                child: _QuickActionTile(
                                  key: const Key('home_quick_planner'),
                                  icon: Icons.calendar_month_rounded,
                                  label: 'Meal planner',
                                  onTap: () => openMealPlanner(context),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: _QuickActionTile(
                                  key: const Key('home_quick_shopping'),
                                  icon: Icons.shopping_bag_outlined,
                                  label: 'Shopping list',
                                  onTap: () => openShoppingList(context),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: _QuickActionTile(
                                  key: const Key('home_quick_heritage'),
                                  icon: Icons.auto_stories_outlined,
                                  label: 'Heritage stories',
                                  onTap: () => openHeritageStories(context),
                                ),
                              ),
                            ],
                          ),
                          if (state.recipes.isEmpty) ...<Widget>[
                            const SizedBox(height: 40),
                            Text(
                              'Your recipe library is empty.',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ],
                          if (featured.isNotEmpty) ...<Widget>[
                            const SizedBox(height: 26),
                            SectionHeader(
                              title: 'Featured recipes',
                              subtitle: 'Handpicked heritage favourites',
                              actionLabel: 'See all',
                              onAction: widget.onOpenAllRecipes,
                            ),
                            const SizedBox(height: 12),
                            SizedBox(
                              height: 300,
                              child: ListView.separated(
                                key: const Key('home_featured_list'),
                                scrollDirection: Axis.horizontal,
                                clipBehavior: Clip.none,
                                itemCount: featured.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(width: 14),
                                itemBuilder: (context, index) {
                                  final recipe = featured[index];
                                  return SizedBox(
                                    width: 286,
                                    child: RecipeCard(
                                      key: ValueKey<String>(
                                        'home_featured_${recipe.id}',
                                      ),
                                      variant: RecipeCardVariant.featured,
                                      recipe: recipe,
                                      isFavourite:
                                          state.isFavourite(recipe.id),
                                      onToggleFavourite: () =>
                                          state.toggleFavourite(recipe.id),
                                      onTap: () =>
                                          openRecipeDetails(context, recipe),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ],
                          if (categories.isNotEmpty) ...<Widget>[
                            const SizedBox(height: 28),
                            SectionHeader(
                              title: 'Explore by category',
                              subtitle: 'Find your next favourite by course or diet',
                              actionLabel: 'All categories',
                              onAction: widget.onOpenCategories,
                            ),
                            const SizedBox(height: 12),
                            SizedBox(
                              height: 124,
                              child: ListView.separated(
                                key: const Key('home_categories_list'),
                                scrollDirection: Axis.horizontal,
                                clipBehavior: Clip.none,
                                itemCount: categories.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(width: 12),
                                itemBuilder: (context, index) {
                                  final category = categories[index];
                                  return _HomeCategoryTile(
                                    category: category,
                                    count: state.recipeCountForCategory(
                                      category.id,
                                    ),
                                    onTap: () =>
                                        widget.onOpenCategory(category.id),
                                  );
                                },
                              ),
                            ),
                          ],
                          if (regions.isNotEmpty) ...<Widget>[
                            const SizedBox(height: 28),
                            SectionHeader(
                              title: 'Regional collections',
                              subtitle: 'Taste the character of a place',
                            ),
                            const SizedBox(height: 12),
                            SizedBox(
                              height: 82,
                              child: ListView.separated(
                                key: const Key('home_regions_list'),
                                scrollDirection: Axis.horizontal,
                                clipBehavior: Clip.none,
                                itemCount: regions.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(width: 12),
                                itemBuilder: (context, index) {
                                  final region = regions[index];
                                  return _RegionTile(
                                    region: region,
                                    count: state.recipesForRegion(region).length,
                                    onTap: () => widget.onOpenRegion(region),
                                  );
                                },
                              ),
                            ),
                          ],
                          if (popular.isNotEmpty) ...<Widget>[
                            const SizedBox(height: 28),
                            SectionHeader(
                              title: 'Popular dishes',
                              subtitle: 'Loved across kitchens and generations',
                              actionLabel: 'Explore all',
                              onAction: widget.onOpenAllRecipes,
                            ),
                            const SizedBox(height: 12),
                            GridView.builder(
                              key: const Key('home_popular_grid'),
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              padding: EdgeInsets.zero,
                              gridDelegate:
                                  const SliverGridDelegateWithMaxCrossAxisExtent(
                                maxCrossAxisExtent: 250,
                                mainAxisExtent: 224,
                                crossAxisSpacing: 14,
                                mainAxisSpacing: 14,
                              ),
                              itemCount: popular.length,
                              itemBuilder: (context, index) {
                                final recipe = popular[index];
                                return RecipeCard(
                                  key: ValueKey<String>(
                                    'home_popular_${recipe.id}',
                                  ),
                                  recipe: recipe,
                                  isFavourite: state.isFavourite(recipe.id),
                                  onToggleFavourite: () =>
                                      state.toggleFavourite(recipe.id),
                                  onTap: () =>
                                      openRecipeDetails(context, recipe),
                                );
                              },
                            ),
                          ],
                          if (recent.isNotEmpty) ...<Widget>[
                            const SizedBox(height: 28),
                            SectionHeader(
                              title: 'Recently added',
                              subtitle: 'Fresh from the sample collection',
                              actionLabel: 'See all',
                              onAction: widget.onOpenAllRecipes,
                            ),
                            const SizedBox(height: 12),
                            SizedBox(
                              height: 224,
                              child: ListView.separated(
                                key: const Key('home_recent_list'),
                                scrollDirection: Axis.horizontal,
                                clipBehavior: Clip.none,
                                itemCount: recent.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(width: 12),
                                itemBuilder: (context, index) {
                                  final recipe = recent[index];
                                  return SizedBox(
                                    width: 190,
                                    child: RecipeCard(
                                      key: ValueKey<String>(
                                        'home_recent_${recipe.id}',
                                      ),
                                      recipe: recipe,
                                      isFavourite:
                                          state.isFavourite(recipe.id),
                                      onToggleFavourite: () =>
                                          state.toggleFavourite(recipe.id),
                                      onTap: () =>
                                          openRecipeDetails(context, recipe),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ],
                          const SizedBox(height: 28),
                          SectionHeader(
                            title: 'Your favourites',
                            subtitle: favourites.isEmpty
                                ? 'Keep the dishes you love close at hand'
                                : '${favourites.length} saved ${favourites.length == 1 ? 'recipe' : 'recipes'} on this device',
                            actionLabel: favourites.isEmpty ? null : 'See all',
                            onAction:
                                favourites.isEmpty ? null : widget.onOpenFavourites,
                          ),
                          const SizedBox(height: 12),
                          if (favourites.isEmpty)
                            Card(
                              key: const Key('home_favourites_prompt'),
                              child: InkWell(
                                onTap: widget.onOpenFavourites,
                                borderRadius: BorderRadius.circular(20),
                                child: Padding(
                                  padding: const EdgeInsets.all(14),
                                  child: Row(
                                    children: <Widget>[
                                      Container(
                                        width: 46,
                                        height: 46,
                                        decoration: BoxDecoration(
                                          color: Theme.of(context)
                                              .colorScheme
                                              .primaryContainer,
                                          shape: BoxShape.circle,
                                        ),
                                        child: Icon(
                                          Icons.favorite_border_rounded,
                                          color: Theme.of(context)
                                              .colorScheme
                                              .onPrimaryContainer,
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: <Widget>[
                                            Text(
                                              'Save recipes you love',
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .titleMedium
                                                  ?.copyWith(
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                            ),
                                            const SizedBox(height: 3),
                                            Text(
                                              'Tap the heart on any recipe to keep it here for quick offline access.',
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .bodySmall
                                                  ?.copyWith(
                                                    color: Theme.of(context)
                                                        .colorScheme
                                                        .onSurfaceVariant,
                                                  ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      Icon(
                                        Icons.chevron_right_rounded,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurfaceVariant,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            )
                          else
                            SizedBox(
                              height: 224,
                              child: ListView.separated(
                                key: const Key('home_favourites_list'),
                                scrollDirection: Axis.horizontal,
                                clipBehavior: Clip.none,
                                itemCount: favourites.length > 8
                                    ? 8
                                    : favourites.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(width: 12),
                                itemBuilder: (context, index) {
                                  final recipe = favourites[index];
                                  return SizedBox(
                                    width: 190,
                                    child: RecipeCard(
                                      key: ValueKey<String>(
                                        'home_favourite_${recipe.id}',
                                      ),
                                      recipe: recipe,
                                      isFavourite: true,
                                      onToggleFavourite: () =>
                                          state.toggleFavourite(recipe.id),
                                      onTap: () =>
                                          openRecipeDetails(context, recipe),
                                    ),
                                  );
                                },
                              ),
                            ),
                          const SizedBox(height: 28),
                          Center(
                            child: Wrap(
                              alignment: WrapAlignment.center,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: 6,
                              children: <Widget>[
                                Icon(
                                  Icons.wifi_off_rounded,
                                  size: 14,
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant,
                                ),
                                Text(
                                  'Curated sample collection  •  Works offline',
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.copyWith(
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurfaceVariant,
                                      ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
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

class _GreetingHeader extends StatelessWidget {
  const _GreetingHeader();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Icon(
                    Icons.spa_rounded,
                    size: 16,
                    color: scheme.primary,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      'Namaste, food explorer',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: scheme.primary,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.2,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'What shall we cook today?',
                key: const Key('home_greeting'),
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Semantics(
          label: 'Cookiva logo',
          child: RecipeImage(
            assetPath: 'assets/images/app_icon.png',
            width: 50,
            height: 50,
            borderRadius: BorderRadius.circular(16),
            fallbackIcon: Icons.restaurant_menu_rounded,
          ),
        ),
      ],
    );
  }
}

class _QuickActionTile extends StatelessWidget {
  const _QuickActionTile({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      color: scheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 9),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(icon, size: 21, color: scheme.primary),
              const SizedBox(height: 4),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: theme.textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurface,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HomeCategoryTile extends StatelessWidget {
  const _HomeCategoryTile({
    required this.category,
    required this.count,
    required this.onTap,
  });

  final RecipeCategory category;
  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return SizedBox(
      width: 138,
      child: Card(
        child: InkWell(
          key: ValueKey<String>('home_category_${category.id}'),
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: scheme.primaryContainer,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    categoryIconData(category.iconKey),
                    size: 19,
                    color: scheme.onPrimaryContainer,
                  ),
                ),
                const Spacer(),
                Text(
                  category.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    height: 1.15,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '$count ${count == 1 ? 'recipe' : 'recipes'}',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: scheme.onSurfaceVariant,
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

class _RegionTile extends StatelessWidget {
  const _RegionTile({
    required this.region,
    required this.count,
    required this.onTap,
  });

  final String region;
  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return SizedBox(
      width: 178,
      child: Card(
        child: InkWell(
          key: ValueKey<String>('home_region_$region'),
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: <Widget>[
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: scheme.tertiaryContainer,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.location_on_rounded,
                    size: 20,
                    color: scheme.onTertiaryContainer,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        region,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '$count ${count == 1 ? 'recipe' : 'recipes'}',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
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
