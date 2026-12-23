import 'package:cookiva/core/utils/recipe_query.dart';
import 'package:cookiva/data/sources/sample_categories.dart';
import 'package:cookiva/data/sources/sample_recipes.dart';
import 'package:cookiva/models/recipe.dart';
import 'package:flutter_test/flutter_test.dart';

Recipe _recipe({
  String id = 'sample',
  String name = 'Sample Dish',
  String description = 'A tasty sample.',
  String category = SampleCategories.breakfast,
  String region = 'Karnataka',
  String culturalOrigin = 'Sample origin.',
  int preparationTime = 10,
  int cookingTime = 10,
  int servings = 2,
  List<String> ingredients = const <String>['Salt'],
  bool isVegetarian = true,
  bool isFeatured = false,
  bool isPopular = false,
  DateTime? createdAt,
}) {
  return Recipe(
    id: id,
    name: name,
    description: description,
    image: 'assets/images/recipes/$id.png',
    category: category,
    region: region,
    culturalOrigin: culturalOrigin,
    preparationTime: preparationTime,
    cookingTime: cookingTime,
    servings: servings,
    ingredients: ingredients,
    instructions: const <String>['Cook it.'],
    cookingTips: const <String>['Taste it.'],
    isVegetarian: isVegetarian,
    isFeatured: isFeatured,
    isPopular: isPopular,
    createdAt: createdAt ?? DateTime.utc(2026, 1, 1),
  );
}

void main() {
  group('RecipeQuery.matchesCategory', () {
    final vegBreakfast = _recipe(
      id: 'veg_dish',
      category: SampleCategories.breakfast,
      isVegetarian: true,
    );
    final nonVegDinner = _recipe(
      id: 'non_veg_dish',
      category: SampleCategories.dinner,
      isVegetarian: false,
    );

    test('null or empty category matches everything', () {
      expect(RecipeQuery.matchesCategory(vegBreakfast, null), isTrue);
      expect(RecipeQuery.matchesCategory(nonVegDinner, ''), isTrue);
    });

    test('matches a regular category by its primary course', () {
      expect(
        RecipeQuery.matchesCategory(vegBreakfast, SampleCategories.breakfast),
        isTrue,
      );
      expect(
        RecipeQuery.matchesCategory(vegBreakfast, SampleCategories.dinner),
        isFalse,
      );
    });

    test('dietary categories match the vegetarian flag, not the course', () {
      expect(
        RecipeQuery.matchesCategory(vegBreakfast, SampleCategories.vegetarian),
        isTrue,
      );
      expect(
        RecipeQuery.matchesCategory(
          vegBreakfast,
          SampleCategories.nonVegetarian,
        ),
        isFalse,
      );
      expect(
        RecipeQuery.matchesCategory(
          nonVegDinner,
          SampleCategories.nonVegetarian,
        ),
        isTrue,
      );
      expect(
        RecipeQuery.matchesCategory(nonVegDinner, SampleCategories.vegetarian),
        isFalse,
      );
    });
  });

  group('RecipeQuery.matchesQuery', () {
    final recipe = _recipe(
      name: 'Palak Paneer',
      description: 'Soft cubes in a creamy spinach gravy.',
      category: SampleCategories.dinner,
      region: 'Punjab',
      culturalOrigin: 'A North Indian vegetarian favourite.',
      ingredients: const <String>['250 g paneer', 'Fresh spinach', 'Ginger'],
    );

    test('empty or whitespace queries match everything', () {
      expect(RecipeQuery.matchesQuery(recipe, ''), isTrue);
      expect(RecipeQuery.matchesQuery(recipe, '   '), isTrue);
    });

    test('is case-insensitive and searches names', () {
      expect(RecipeQuery.matchesQuery(recipe, 'palak'), isTrue);
      expect(RecipeQuery.matchesQuery(recipe, 'PANEER'), isTrue);
    });

    test('searches descriptions, regions, category labels and ingredients', () {
      expect(RecipeQuery.matchesQuery(recipe, 'spinach'), isTrue);
      expect(RecipeQuery.matchesQuery(recipe, 'punjab'), isTrue);
      expect(RecipeQuery.matchesQuery(recipe, 'dinner'), isTrue);
      expect(RecipeQuery.matchesQuery(recipe, 'ginger'), isTrue);
      expect(RecipeQuery.matchesQuery(recipe, 'north indian'), isTrue);
    });

    test('requires every token of a multi-word query to match', () {
      expect(RecipeQuery.matchesQuery(recipe, 'palak punjab'), isTrue);
      expect(RecipeQuery.matchesQuery(recipe, 'palak kerala'), isFalse);
      expect(RecipeQuery.matchesQuery(recipe, 'dosa'), isFalse);
    });
  });

  group('RecipeQuery.matchesDietary and matchesRegion', () {
    final veg = _recipe(isVegetarian: true, region: 'Kerala');
    final nonVeg = _recipe(isVegetarian: false, region: 'Goa');

    test('dietary filter handles all three options', () {
      expect(RecipeQuery.matchesDietary(veg, DietaryFilter.all), isTrue);
      expect(RecipeQuery.matchesDietary(nonVeg, DietaryFilter.all), isTrue);

      expect(RecipeQuery.matchesDietary(veg, DietaryFilter.vegetarian), isTrue);
      expect(
        RecipeQuery.matchesDietary(nonVeg, DietaryFilter.vegetarian),
        isFalse,
      );
      expect(
        RecipeQuery.matchesDietary(nonVeg, DietaryFilter.nonVegetarian),
        isTrue,
      );
      expect(
        RecipeQuery.matchesDietary(veg, DietaryFilter.nonVegetarian),
        isFalse,
      );
    });

    test('region matching ignores case and treats blank as all regions', () {
      expect(RecipeQuery.matchesRegion(veg, null), isTrue);
      expect(RecipeQuery.matchesRegion(veg, ''), isTrue);
      expect(RecipeQuery.matchesRegion(veg, 'kerala'), isTrue);
      expect(RecipeQuery.matchesRegion(veg, 'KERALA'), isTrue);
      expect(RecipeQuery.matchesRegion(veg, 'Goa'), isFalse);
    });

    test('filter labels are user friendly', () {
      expect(DietaryFilter.all.label, 'All diets');
      expect(DietaryFilter.vegetarian.label, 'Vegetarian');
      expect(DietaryFilter.nonVegetarian.label, 'Non-Vegetarian');
      for (final option in RecipeSortOption.values) {
        expect(option.label.trim(), isNotEmpty);
      }
    });
  });

  group('RecipeQuery.filter and sorting', () {
    final recipes = <Recipe>[
      _recipe(
        id: 'z_quick',
        name: 'Zesty Poha',
        category: SampleCategories.breakfast,
        region: 'Maharashtra',
        preparationTime: 5,
        cookingTime: 5,
        isFeatured: true,
        isPopular: false,
        createdAt: DateTime.utc(2026, 1, 1),
      ),
      _recipe(
        id: 'a_slow',
        name: 'Aloo Curry',
        category: SampleCategories.dinner,
        region: 'Punjab',
        preparationTime: 20,
        cookingTime: 25,
        isFeatured: false,
        isPopular: true,
        isVegetarian: false,
        createdAt: DateTime.utc(2026, 3, 1),
      ),
      _recipe(
        id: 'm_mid',
        name: 'Mango Rice',
        category: SampleCategories.lunch,
        region: 'Karnataka',
        preparationTime: 10,
        cookingTime: 15,
        isFeatured: true,
        isPopular: true,
        createdAt: DateTime.utc(2026, 2, 1),
      ),
    ];

    test('featured sort orders featured, then popular, then name', () {
      final sorted = RecipeQuery.sortRecipes(
        recipes.reversed.toList(),
        RecipeSortOption.featured,
      );
      expect(
        sorted.map((recipe) => recipe.id).toList(),
        <String>['m_mid', 'z_quick', 'a_slow'],
      );
    });

    test('name sorts order alphabetically in both directions', () {
      expect(
        RecipeQuery.sortRecipes(recipes, RecipeSortOption.nameAZ)
            .map((recipe) => recipe.id)
            .toList(),
        <String>['a_slow', 'm_mid', 'z_quick'],
      );
      expect(
        RecipeQuery.sortRecipes(recipes, RecipeSortOption.nameZA)
            .map((recipe) => recipe.id)
            .toList(),
        <String>['z_quick', 'm_mid', 'a_slow'],
      );
    });

    test('quickest sort orders by total time', () {
      expect(
        RecipeQuery.sortRecipes(recipes, RecipeSortOption.quickest)
            .map((recipe) => recipe.id)
            .toList(),
        <String>['z_quick', 'm_mid', 'a_slow'],
      );
    });

    test('newest sort orders by createdAt descending', () {
      expect(
        RecipeQuery.sortRecipes(recipes, RecipeSortOption.newest)
            .map((recipe) => recipe.id)
            .toList(),
        <String>['a_slow', 'm_mid', 'z_quick'],
      );
    });

    test('sorting does not mutate the input list', () {
      final input = <Recipe>[recipes[0], recipes[2], recipes[1]];
      final before = input.map((recipe) => recipe.id).toList();
      RecipeQuery.sortRecipes(input, RecipeSortOption.nameAZ);
      expect(input.map((recipe) => recipe.id).toList(), before);
    });

    test('combines search, category, region and dietary filters', () {
      final result = RecipeQuery.filter(
        recipes: recipes,
        region: 'Karnataka',
        dietary: DietaryFilter.vegetarian,
        categoryId: SampleCategories.lunch,
      );
      expect(result.map((recipe) => recipe.id).toList(), <String>['m_mid']);

      final bothFeatured = RecipeQuery.filter(recipes: recipes, query: 'a');
      expect(bothFeatured, hasLength(3));
      expect(bothFeatured.first.isFeatured, isTrue);
    });

    test('returns an empty list when nothing matches', () {
      final result = RecipeQuery.filter(
        recipes: recipes,
        query: 'pizza',
      );
      expect(result, isEmpty);
    });

    test('regions returns sorted distinct region names', () {
      expect(
        RecipeQuery.regions(recipes),
        <String>['Karnataka', 'Maharashtra', 'Punjab'],
      );
    });
  });

  group('RecipeQuery against the bundled catalogue', () {
    test('dietary filters partition the whole catalogue', () {
      final veg = RecipeQuery.filter(
        recipes: sampleRecipes,
        dietary: DietaryFilter.vegetarian,
      );
      final nonVeg = RecipeQuery.filter(
        recipes: sampleRecipes,
        dietary: DietaryFilter.nonVegetarian,
      );

      expect(veg, isNotEmpty);
      expect(nonVeg, isNotEmpty);
      expect(veg.length + nonVeg.length, sampleRecipes.length);
      expect(veg.every((recipe) => recipe.isVegetarian), isTrue);
      expect(nonVeg.every((recipe) => !recipe.isVegetarian), isTrue);
    });

    test('every category filter returns at least one recipe', () {
      for (final category in SampleCategories.all) {
        final results = RecipeQuery.filter(
          recipes: sampleRecipes,
          categoryId: category.id,
        );
        expect(results, isNotEmpty, reason: category.id);
      }
    });

    test('search finds a recipe by a regional ingredient', () {
      final results = RecipeQuery.filter(
        recipes: sampleRecipes,
        query: 'tamarind',
      );
      expect(results, isNotEmpty);
      expect(
        results.every((recipe) {
          final haystack = <String>[
            recipe.name,
            recipe.description,
            recipe.region,
            recipe.culturalOrigin,
            ...recipe.ingredients,
          ].join(' ').toLowerCase();
          return haystack.contains('tamarind');
        }),
        isTrue,
      );
    });

    test('all regions in the catalogue are distinct and sorted', () {
      final regions = RecipeQuery.regions(sampleRecipes);
      expect(regions, equals(<String>[...regions]..sort()));
      expect(regions.toSet(), hasLength(regions.length));
      expect(regions.length, greaterThanOrEqualTo(10));
    });
  });
}
