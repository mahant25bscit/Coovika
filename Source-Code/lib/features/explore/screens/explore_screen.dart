import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/constants/app_strings.dart';
import '../../../model/recipe.dart';
import '../../../repositories/recipe_repository.dart';
import '../../../shared/widgets/coovika_components.dart';
import '../../../shared/widgets/recipe_visuals.dart';

/// Offline recipe browser backed by the local recipe repository.
class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key, this.repository});

  final RecipeRepository? repository;

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  late final RecipeRepository _repository;
  late Future<List<Recipe>> _recipesFuture;
  String _searchQuery = '';
  String _selectedCategory = AppStrings.homeCategoryAll;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? RecipeRepository();
    _recipesFuture = _repository.getRecipes();
  }

  void _reload() {
    setState(() {
      _recipesFuture = _repository.getRecipes();
    });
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
      body: FutureBuilder<List<Recipe>>(
        future: _recipesFuture,
        builder: (BuildContext context, AsyncSnapshot<List<Recipe>> snapshot) {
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

          final List<Recipe>? storedRecipes = snapshot.data;
          if (storedRecipes == null) {
            return const CoovikaErrorState(
              message: 'The local recipe repository returned no data.',
            );
          }
          if (storedRecipes.isEmpty) {
            return const CoovikaEmptyState(
              icon: Icons.menu_book_outlined,
              title: AppStrings.exploreEmptyTitle,
              message: AppStrings.exploreEmptySubtitle,
            );
          }

          return _buildRecipeList(storedRecipes);
        },
      ),
    );
  }

  Widget _buildRecipeList(List<Recipe> storedRecipes) {
    final List<Recipe> recipes = _filter(storedRecipes);
    final List<String> categories = <String>[
      AppStrings.homeCategoryAll,
      ...<String>{
        for (final Recipe recipe in storedRecipes) recipe.category.name,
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
          for (final Recipe recipe in recipes)
            CoovikaRecipeCard(
              title: recipe.name,
              subtitle: '${recipe.region.name} · ${recipe.culturalStory.title}',
              price: '₹${recipe.priceRupees}',
              rating: recipe.rating.toStringAsFixed(1),
              icon: RecipeVisuals.iconFor(recipe),
            ),
      ],
    );
  }
}
