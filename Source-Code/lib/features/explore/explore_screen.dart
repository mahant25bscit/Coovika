import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';
import '../../core/utils/category_icons.dart';
import '../../core/utils/recipe_query.dart';
import '../../services/cookiva_scope.dart';
import '../../services/explore_controller.dart';
import '../../widgets/category_chip.dart';
import '../../widgets/empty_state_view.dart';
import '../../widgets/recipe_card.dart';
import '../recipes/recipe_details_screen.dart';

/// Explore tab: live search, category / region / dietary filters, sorting and
/// a responsive recipe grid.
class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key, required this.controller});

  final ExploreController controller;

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(text: widget.controller.query);
    widget.controller.addListener(_handleControllerChanged);
  }

  @override
  void didUpdateWidget(covariant ExploreScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_handleControllerChanged);
      widget.controller.addListener(_handleControllerChanged);
      _syncSearchText();
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_handleControllerChanged);
    _searchController.dispose();
    super.dispose();
  }

  void _handleControllerChanged() {
    _syncSearchText();
    if (mounted) setState(() {});
  }

  void _syncSearchText() {
    final query = widget.controller.query;
    if (_searchController.text != query) {
      _searchController.value = TextEditingValue(
        text: query,
        selection: TextSelection.collapsed(offset: query.length),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final state = CookivaScope.of(context);
    final controller = widget.controller;

    final results = RecipeQuery.filter(
      recipes: state.recipes,
      query: controller.query,
      categoryId: controller.categoryId,
      region: controller.region,
      dietary: controller.dietary,
      sort: controller.sort,
    );
    final categories = state.categories;
    final regions = state.regions;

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
            key: const PageStorageKey<String>('explore_scroll'),
            slivers: <Widget>[
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    horizontalPadding,
                    16,
                    horizontalPadding,
                    0,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Explore Recipes',
                        key: const Key('explore_title'),
                        style: theme.textTheme.headlineMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Search, filter and sort the offline collection',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        key: const Key('explore_search_field'),
                        controller: _searchController,
                        textInputAction: TextInputAction.search,
                        onChanged: controller.setQuery,
                        decoration: InputDecoration(
                          hintText: 'Search recipes, regions or ingredients',
                          prefixIcon: const Icon(Icons.search_rounded),
                          suffixIcon: controller.query.isEmpty
                              ? null
                              : IconButton(
                                  tooltip: 'Clear search',
                                  icon: const Icon(Icons.close_rounded),
                                  onPressed: () =>
                                      controller.setQuery(''),
                                ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      const _FilterLabel('Category'),
                      const SizedBox(height: 4),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        clipBehavior: Clip.none,
                        child: Row(
                          children: <Widget>[
                            CategoryChip(
                              key: const ValueKey<String>(
                                'explore_category_all',
                              ),
                              label: 'All',
                              icon: Icons.apps_rounded,
                              selected: controller.categoryId == null,
                              onSelected: () => controller.setCategory(null),
                            ),
                            for (final category in categories) ...<Widget>[
                              const SizedBox(width: 8),
                              CategoryChip(
                                key: ValueKey<String>(
                                  'explore_category_${category.id}',
                                ),
                                label: category.name,
                                icon: categoryIconData(category.iconKey),
                                selected:
                                    controller.categoryId == category.id,
                                onSelected: () =>
                                    controller.toggleCategory(category.id),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      const _FilterLabel('Region'),
                      const SizedBox(height: 4),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        clipBehavior: Clip.none,
                        child: Row(
                          children: <Widget>[
                            CategoryChip(
                              key: const ValueKey<String>(
                                'explore_region_all',
                              ),
                              label: 'All regions',
                              icon: Icons.public_rounded,
                              selected: controller.region == null,
                              onSelected: () => controller.setRegion(null),
                            ),
                            for (final region in regions) ...<Widget>[
                              const SizedBox(width: 8),
                              CategoryChip(
                                key: ValueKey<String>(
                                  'explore_region_$region',
                                ),
                                label: region,
                                icon: Icons.location_on_outlined,
                                selected: controller.region == region,
                                onSelected: () => controller.setRegion(
                                  controller.region == region ? null : region,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      const _FilterLabel('Diet'),
                      const SizedBox(height: 4),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        clipBehavior: Clip.none,
                        child: Row(
                          children: <Widget>[
                            for (final filter in DietaryFilter.values) ...<Widget>[
                              if (filter != DietaryFilter.all)
                                const SizedBox(width: 8),
                              CategoryChip(
                                key: ValueKey<String>(
                                  'explore_diet_${filter.name}',
                                ),
                                label: filter.label,
                                icon: switch (filter) {
                                  DietaryFilter.all => Icons.restaurant_rounded,
                                  DietaryFilter.vegetarian => Icons.eco_rounded,
                                  DietaryFilter.nonVegetarian =>
                                    Icons.kebab_dining_rounded,
                                },
                                selected: controller.dietary == filter,
                                onSelected: () =>
                                    controller.setDietary(filter),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        runSpacing: 8,
                        children: <Widget>[
                          Text(
                            '${results.length} of ${state.recipes.length} ${state.recipes.length == 1 ? 'recipe' : 'recipes'}',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              if (controller.hasActiveFilters)
                                TextButton(
                                  key: const Key('explore_clear_filters'),
                                  onPressed: controller.clearFilters,
                                  child: Text(
                                    'Clear all (${controller.activeFilterCount})',
                                  ),
                                ),
                              const SizedBox(width: 4),
                              PopupMenuButton<RecipeSortOption>(
                                key: const Key('explore_sort_button'),
                                tooltip: 'Sort recipes',
                                initialValue: controller.sort,
                                onSelected: controller.setSort,
                                itemBuilder: (context) {
                                  return <PopupMenuEntry<RecipeSortOption>>[
                                    for (final option
                                        in RecipeSortOption.values)
                                      PopupMenuItem<RecipeSortOption>(
                                        value: option,
                                        child: Row(
                                          children: <Widget>[
                                            SizedBox(
                                              width: 22,
                                              child: option == controller.sort
                                                  ? Icon(
                                                      Icons.check_rounded,
                                                      size: 18,
                                                      color: scheme.primary,
                                                    )
                                                  : null,
                                            ),
                                            const SizedBox(width: 8),
                                            Text(option.label),
                                          ],
                                        ),
                                      ),
                                  ];
                                },
                                child: Container(
                                  height: 48,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                  ),
                                  decoration: BoxDecoration(
                                    color: scheme.surface,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: scheme.outlineVariant,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: <Widget>[
                                      Icon(
                                        Icons.swap_vert_rounded,
                                        size: 18,
                                        color: scheme.onSurfaceVariant,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        controller.sort.label,
                                        style: theme.textTheme.labelMedium
                                            ?.copyWith(
                                              fontWeight: FontWeight.w700,
                                            ),
                                      ),
                                      Icon(
                                        Icons.arrow_drop_down_rounded,
                                        size: 20,
                                        color: scheme.onSurfaceVariant,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                    ],
                  ),
                ),
              ),
              if (results.isEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 18, bottom: 32),
                    child: EmptyStateView(
                      icon: Icons.search_off_rounded,
                      title: 'No recipes found',
                      message: controller.query.trim().isNotEmpty
                          ? 'We could not find a recipe matching "${controller.query.trim()}". Try a different search or clear a filter.'
                          : 'No recipe matches this combination of filters. Try relaxing one of them.',
                      actionLabel: 'Clear all filters',
                      onAction: controller.clearFilters,
                    ),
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
                        final recipe = results[index];
                        return RecipeCard(
                          key: ValueKey<String>('explore_recipe_${recipe.id}'),
                          recipe: recipe,
                          isFavourite: state.isFavourite(recipe.id),
                          onToggleFavourite: () =>
                              state.toggleFavourite(recipe.id),
                          onTap: () => openRecipeDetails(context, recipe),
                        );
                      },
                      childCount: results.length,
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

class _FilterLabel extends StatelessWidget {
  const _FilterLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w700,
            ),
      ),
    );
  }
}
