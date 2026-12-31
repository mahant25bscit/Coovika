import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/constants/app_strings.dart';
import '../../../features/recipe_details/screens/recipe_details_screen.dart';
import '../../../model/ingredient.dart';
import '../../../model/recipe.dart';
import '../../../repositories/recipe_repository.dart';
import '../../../shared/widgets/coovika_components.dart';
import '../../../shared/widgets/recipe_card.dart';
import '../../../shared/widgets/recipe_collection_view.dart';

enum _RecipeSort { recommended, name, cookingTime, rating }

enum _RecipeCollection { all, featured, popular, recent }

/// Offline recipe browser with local search, filters and sorting.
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
  final TextEditingController _searchController = TextEditingController();
  Set<String> _favoriteRecipeIds = <String>{};
  List<String> _recentSearches = <String>[];
  String _searchQuery = '';
  String _selectedCategory = AppStrings.homeCategoryAll;
  String _selectedRegion = AppStrings.exploreRegionAll;
  _RecipeCollection _collection = _RecipeCollection.all;
  bool _quickOnly = false;
  _RecipeSort _sort = _RecipeSort.recommended;
  RecipeCardLayout _layout = RecipeCardLayout.list;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? RecipeRepository();
    _catalogFuture = _loadCatalog();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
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
    final List<String> recentSearches = await _repository.getRecentSearches();
    _favoriteRecipeIds = <String>{...catalog.favoriteRecipeIds};
    _recentSearches = recentSearches;
    return catalog;
  }

  Future<void> _recordSearch(String value) async {
    final String query = value.trim();
    if (query.isEmpty) return;
    try {
      await _repository.addRecentSearch(query);
      if (!mounted) return;
      setState(() {
        _recentSearches = <String>[
          query,
          ..._recentSearches.where(
            (String entry) => entry.toLowerCase() != query.toLowerCase(),
          ),
        ].take(RecipeRepository.maxRecentSearches).toList();
      });
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save recent search: $error')),
      );
    }
  }

  Future<void> _clearRecentSearches() async {
    try {
      await _repository.clearRecentSearches();
      if (mounted) setState(() => _recentSearches = <String>[]);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not clear recent searches: $error')),
      );
    }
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
    final List<Recipe> results = recipes.where((Recipe recipe) {
      final bool categoryMatches =
          _selectedCategory == AppStrings.homeCategoryAll ||
          recipe.category.name == _selectedCategory;
      final bool regionMatches =
          _selectedRegion == AppStrings.exploreRegionAll ||
          recipe.region.name == _selectedRegion;
      final bool quickMatches = !_quickOnly || recipe.cookingTimeMinutes <= 30;
      final bool collectionMatches = switch (_collection) {
        _RecipeCollection.all => true,
        _RecipeCollection.featured => recipe.isFeatured,
        _RecipeCollection.popular => recipe.isPopular,
        _RecipeCollection.recent => recipe.isRecent,
      };
      final bool queryMatches =
          query.isEmpty ||
          <String>[
            recipe.name,
            recipe.description,
            recipe.category.name,
            recipe.region.name,
            recipe.region.state,
            recipe.culturalStory.title,
            ...recipe.ingredients.map(
              (Ingredient ingredient) => ingredient.name,
            ),
          ].any((String value) => value.toLowerCase().contains(query));
      return categoryMatches &&
          regionMatches &&
          quickMatches &&
          collectionMatches &&
          queryMatches;
    }).toList();

    switch (_sort) {
      case _RecipeSort.recommended:
        results.sort((Recipe a, Recipe b) {
          final int aRank = (a.isFeatured ? 2 : 0) + (a.isPopular ? 1 : 0);
          final int bRank = (b.isFeatured ? 2 : 0) + (b.isPopular ? 1 : 0);
          final int byRank = bRank.compareTo(aRank);
          return byRank == 0 ? b.rating.compareTo(a.rating) : byRank;
        });
      case _RecipeSort.name:
        results.sort(
          (Recipe a, Recipe b) =>
              a.name.toLowerCase().compareTo(b.name.toLowerCase()),
        );
      case _RecipeSort.cookingTime:
        results.sort(
          (Recipe a, Recipe b) =>
              a.cookingTimeMinutes.compareTo(b.cookingTimeMinutes),
        );
      case _RecipeSort.rating:
        results.sort((Recipe a, Recipe b) => b.rating.compareTo(a.rating));
    }
    return results;
  }

  bool get _hasActiveFilters =>
      _searchQuery.isNotEmpty ||
      _selectedCategory != AppStrings.homeCategoryAll ||
      _selectedRegion != AppStrings.exploreRegionAll ||
      _collection != _RecipeCollection.all ||
      _quickOnly ||
      _sort != _RecipeSort.recommended;

  void _clearFilters() {
    setState(() {
      _searchQuery = '';
      _searchController.clear();
      _selectedCategory = AppStrings.homeCategoryAll;
      _selectedRegion = AppStrings.exploreRegionAll;
      _collection = _RecipeCollection.all;
      _quickOnly = false;
      _sort = _RecipeSort.recommended;
    });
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
    final RecipeCatalog catalog = await _repository.getCatalog();
    setState(() {
      _favoriteRecipeIds = <String>{...catalog.favoriteRecipeIds};
    });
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
    final List<String> regions = <String>[
      AppStrings.exploreRegionAll,
      ...<String>{
        for (final Recipe recipe in catalog.recipes) recipe.region.name,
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
          controller: _searchController,
          showClearButton: _searchQuery.isNotEmpty,
          onClear: () {
            _searchController.clear();
            setState(() => _searchQuery = '');
          },
          onChanged: (String value) {
            setState(() => _searchQuery = value);
          },
          onSubmitted: _recordSearch,
        ),
        if (_searchQuery.isEmpty && _recentSearches.isNotEmpty) ...<Widget>[
          const SizedBox(height: AppConstants.spacingSm),
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  AppStrings.exploreRecentSearches,
                  style: Theme.of(context).textTheme.labelLarge,
                ),
              ),
              TextButton(
                onPressed: _clearRecentSearches,
                child: const Text(AppStrings.exploreClearRecentSearches),
              ),
            ],
          ),
          Wrap(
            spacing: AppConstants.spacingSm,
            children: _recentSearches
                .map(
                  (String query) => ActionChip(
                    label: Text(query),
                    onPressed: () {
                      _searchController.text = query;
                      setState(() => _searchQuery = query);
                    },
                  ),
                )
                .toList(),
          ),
        ],
        const SizedBox(height: AppConstants.spacingMd),
        Text(
          AppStrings.exploreCategoriesTitle,
          style: Theme.of(context).textTheme.titleMedium
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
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
        Text(
          AppStrings.exploreCollectionsTitle,
          style: Theme.of(context).textTheme.titleMedium
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: AppConstants.spacingXs),
        Wrap(
          spacing: AppConstants.spacingSm,
          children:
              <_RecipeCollection>[
                _RecipeCollection.all,
                _RecipeCollection.featured,
                _RecipeCollection.popular,
                _RecipeCollection.recent,
              ].map((_RecipeCollection collection) {
                final String label = switch (collection) {
                  _RecipeCollection.all => AppStrings.exploreCollectionAll,
                  _RecipeCollection.featured =>
                    AppStrings.exploreCollectionFeatured,
                  _RecipeCollection.popular =>
                    AppStrings.exploreCollectionPopular,
                  _RecipeCollection.recent =>
                    AppStrings.exploreCollectionRecent,
                };
                return ChoiceChip(
                  label: Text(label),
                  selected: _collection == collection,
                  onSelected: (_) => setState(() => _collection = collection),
                );
              }).toList(),
        ),
        const SizedBox(height: AppConstants.spacingSm),
        DropdownButtonFormField<String>(
          initialValue: _selectedRegion,
          decoration: const InputDecoration(
            labelText: AppStrings.exploreRegionsTitle,
            prefixIcon: Icon(Icons.place_outlined),
            border: OutlineInputBorder(),
          ),
          items: regions
              .map(
                (String region) => DropdownMenuItem<String>(
                  value: region,
                  child: Text(region),
                ),
              )
              .toList(),
          onChanged: (String? region) {
            if (region != null) setState(() => _selectedRegion = region);
          },
        ),
        const SizedBox(height: AppConstants.spacingSm),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            FilterChip(
              label: const Text(AppStrings.exploreQuickFilter),
              selected: _quickOnly,
              avatar: const Icon(Icons.bolt_outlined, size: 18),
              onSelected: (bool value) => setState(() => _quickOnly = value),
            ),
            DropdownButton<_RecipeSort>(
              value: _sort,
              underline: const SizedBox.shrink(),
              icon: const Icon(Icons.sort),
              items: const <DropdownMenuItem<_RecipeSort>>[
                DropdownMenuItem(
                  value: _RecipeSort.recommended,
                  child: Text(AppStrings.exploreSortRecommended),
                ),
                DropdownMenuItem(
                  value: _RecipeSort.name,
                  child: Text(AppStrings.exploreSortName),
                ),
                DropdownMenuItem(
                  value: _RecipeSort.cookingTime,
                  child: Text(AppStrings.exploreSortCookingTime),
                ),
                DropdownMenuItem(
                  value: _RecipeSort.rating,
                  child: Text(AppStrings.exploreSortRating),
                ),
              ],
              onChanged: (_RecipeSort? value) {
                if (value != null) setState(() => _sort = value);
              },
            ),
          ],
        ),
        Row(
          children: <Widget>[
            Expanded(
              child: Text(
                '${recipes.length} recipes',
                style: Theme.of(context).textTheme.labelLarge,
              ),
            ),
            if (_hasActiveFilters)
              TextButton.icon(
                onPressed: _clearFilters,
                icon: const Icon(Icons.filter_alt_off_outlined),
                label: const Text(AppStrings.exploreClearFilters),
              ),
          ],
        ),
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
            onRecipeTap: _openRecipe,
          ),
      ],
    );
  }
}
