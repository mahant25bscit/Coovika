import 'dart:convert';
import 'dart:io';

import 'package:cookiva/data/sources/sample_categories.dart';
import 'package:cookiva/data/sources/sample_recipes.dart';
import 'package:cookiva/models/recipe.dart';
import 'package:cookiva/models/recipe_category.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Recipe model', () {
    final recipe = sampleRecipes.first;

    test('JSON round-trip preserves every field', () {
      final decoded = Recipe.fromJson(
        jsonDecode(jsonEncode(recipe.toJson())) as Map<String, dynamic>,
      );

      expect(decoded, equals(recipe));
      expect(decoded.ingredients, equals(recipe.ingredients));
      expect(decoded.instructions, equals(recipe.instructions));
      expect(decoded.cookingTips, equals(recipe.cookingTips));
      expect(decoded.createdAt, equals(recipe.createdAt));
    });

    test('SQLite map round-trip preserves every field', () {
      final map = recipe.toMap();
      expect(map['ingredients'], isA<String>());
      expect(map['is_vegetarian'], anyOf(0, 1));

      final decoded = Recipe.fromMap(Map<String, Object?>.of(map));
      expect(decoded, equals(recipe));
    });

    test('fromMap also accepts already-decoded lists and booleans', () {
      final map = <String, Object?>{
        ...recipe.toMap(),
        'ingredients': recipe.ingredients,
        'instructions': recipe.instructions,
        'cooking_tips': recipe.cookingTips,
        'is_vegetarian': recipe.isVegetarian,
        'is_featured': recipe.isFeatured,
        'is_popular': recipe.isPopular,
      };

      expect(Recipe.fromMap(map), equals(recipe));
    });

    test('fromMap handles missing optional list values gracefully', () {
      final map = <String, Object?>{
        ...recipe.toMap(),
        'cooking_tips': null,
      };

      expect(Recipe.fromMap(map).cookingTips, isEmpty);
    });

    test('totalTimeMinutes sums preparation and cooking time', () {
      expect(recipe.totalTimeMinutes, recipe.preparationTime + recipe.cookingTime);
    });

    test('copyWith overrides only the requested fields', () {
      final copy = recipe.copyWith(
        name: 'Renamed Dish',
        isFeatured: !recipe.isFeatured,
        servings: 12,
      );

      expect(copy.name, 'Renamed Dish');
      expect(copy.isFeatured, !recipe.isFeatured);
      expect(copy.servings, 12);
      expect(copy.id, recipe.id);
      expect(copy.description, recipe.description);
      expect(copy.ingredients, equals(recipe.ingredients));
      expect(copy.createdAt, recipe.createdAt);
    });

    test('copyWith with no arguments returns an equal recipe', () {
      expect(recipe.copyWith(), equals(recipe));
      expect(recipe.copyWith().hashCode, recipe.hashCode);
    });

    test('equality is value based', () {
      final same = recipe.copyWith();
      final different = recipe.copyWith(name: '${recipe.name} Special');

      expect(same, equals(recipe));
      expect(different, isNot(equals(recipe)));
      expect(recipe.toString(), contains(recipe.id));
    });

    test('decodes legacy rows with boolean-typed flags', () {
      final map = <String, Object?>{
        ...recipe.toMap(),
        'is_vegetarian': true,
        'is_featured': false,
        'is_popular': true,
      };

      final decoded = Recipe.fromMap(map);
      expect(decoded.isVegetarian, isTrue);
      expect(decoded.isFeatured, isFalse);
      expect(decoded.isPopular, isTrue);
    });
  });

  group('RecipeCategory model', () {
    final category = SampleCategories.all.first;

    test('JSON round-trip preserves every field', () {
      final decoded = RecipeCategory.fromJson(
        jsonDecode(jsonEncode(category.toJson())) as Map<String, dynamic>,
      );

      expect(decoded, equals(category));
    });

    test('SQLite map round-trip preserves every field', () {
      final decoded = RecipeCategory.fromMap(
        Map<String, Object?>.of(category.toMap()),
      );

      expect(decoded, equals(category));
    });

    test('copyWith overrides only the requested fields', () {
      final copy = category.copyWith(name: 'Morning Dishes', sortOrder: 99);

      expect(copy.name, 'Morning Dishes');
      expect(copy.sortOrder, 99);
      expect(copy.id, category.id);
      expect(copy.description, category.description);
      expect(copy.iconKey, category.iconKey);
    });

    test('fromMap defaults a missing sort order to zero', () {
      final map = Map<String, Object?>.of(category.toMap())..remove('sort_order');
      expect(RecipeCategory.fromMap(map).sortOrder, 0);
    });
  });

  group('Bundled sample catalogue', () {
    test('defines the nine expected categories in display order', () {
      final ids = SampleCategories.all.map((category) => category.id).toList();

      expect(ids, <String>[
        'breakfast',
        'lunch',
        'dinner',
        'snacks',
        'sweets',
        'festival',
        'vegetarian',
        'non_vegetarian',
        'regional',
      ]);
      expect(SampleCategories.all.map((category) => category.id).toSet(),
          hasLength(SampleCategories.all.length));
      expect(
        SampleCategories.all.map((category) => category.sortOrder).toList(),
        List<int>.generate(SampleCategories.all.length, (index) => index),
      );
    });

    test('every category has complete metadata and bundled artwork', () {
      for (final category in SampleCategories.all) {
        expect(category.name.trim(), isNotEmpty, reason: category.id);
        expect(category.description.trim(), isNotEmpty, reason: category.id);
        expect(category.iconKey.trim(), isNotEmpty, reason: category.id);
        expect(File(category.image).existsSync(), isTrue,
            reason: 'Missing asset ${category.image}');
        expect(SampleCategories.isKnown(category.id), isTrue);
        expect(SampleCategories.byId(category.id), equals(category));
      }
      expect(SampleCategories.dietaryCategoryIds,
          <String>{'vegetarian', 'non_vegetarian'});
    });

    test('labelFor returns category names and title-cases unknown ids', () {
      expect(SampleCategories.labelFor('breakfast'), 'Breakfast');
      expect(SampleCategories.labelFor('sweets'), 'Traditional Sweets');
      expect(SampleCategories.labelFor('street_food'), 'Street Food');
      expect(SampleCategories.labelFor('regional'), 'Regional Specialties');
    });

    test('contains 27 unique, complete recipes', () {
      expect(sampleRecipes, hasLength(27));
      expect(sampleRecipes.map((recipe) => recipe.id).toSet(), hasLength(27));

      for (final recipe in sampleRecipes) {
        final reason = recipe.id;
        expect(recipe.name.trim(), isNotEmpty, reason: reason);
        expect(recipe.description.trim(), isNotEmpty, reason: reason);
        expect(recipe.culturalOrigin.trim(), isNotEmpty, reason: reason);
        expect(recipe.region.trim(), isNotEmpty, reason: reason);
        expect(SampleCategories.isKnown(recipe.category), isTrue,
            reason: '$reason has unknown category ${recipe.category}');
        expect(recipe.preparationTime, greaterThan(0), reason: reason);
        expect(recipe.cookingTime, greaterThan(0), reason: reason);
        expect(recipe.servings, greaterThan(0), reason: reason);
        expect(recipe.ingredients.length, greaterThanOrEqualTo(3),
            reason: reason);
        expect(recipe.instructions.length, greaterThanOrEqualTo(2),
            reason: reason);
        expect(recipe.cookingTips, isNotEmpty, reason: reason);
        expect(
          recipe.ingredients.every((item) => item.trim().isNotEmpty),
          isTrue,
          reason: reason,
        );
        expect(
          recipe.instructions.every((step) => step.trim().isNotEmpty),
          isTrue,
          reason: reason,
        );
        expect(File(recipe.image).existsSync(), isTrue,
            reason: 'Missing asset ${recipe.image}');
      }
    });

    test('covers every category, multiple regions and both diets', () {
      final coveredCategories =
          sampleRecipes.map((recipe) => recipe.category).toSet();
      final regions = sampleRecipes.map((recipe) => recipe.region).toSet();

      for (final category in SampleCategories.all) {
        final hasRecipes = sampleRecipes.any((recipe) {
          if (category.id == SampleCategories.vegetarian) {
            return recipe.isVegetarian;
          }
          if (category.id == SampleCategories.nonVegetarian) {
            return !recipe.isVegetarian;
          }
          return recipe.category == category.id;
        });
        expect(hasRecipes, isTrue,
            reason: 'No recipe represents ${category.id}');
      }

      expect(coveredCategories.length, greaterThanOrEqualTo(6));
      expect(regions.length, greaterThanOrEqualTo(10));
      expect(sampleRecipes.any((recipe) => recipe.isVegetarian), isTrue);
      expect(sampleRecipes.any((recipe) => !recipe.isVegetarian), isTrue);
      expect(sampleRecipes.any((recipe) => recipe.isFeatured), isTrue);
      expect(sampleRecipes.any((recipe) => recipe.isPopular), isTrue);
    });

    test('has a unique publication timestamp per recipe', () {
      final timestamps =
          sampleRecipes.map((recipe) => recipe.createdAt).toSet();
      expect(timestamps, hasLength(sampleRecipes.length));
    });

    test('app icon and recipe artwork exist in the asset folders', () {
      expect(File('assets/images/app_icon.png').existsSync(), isTrue);
      final recipeImages = Directory('assets/images/recipes')
          .listSync()
          .whereType<File>()
          .where((file) => file.path.endsWith('.png'))
          .toList();
      expect(recipeImages.length, greaterThanOrEqualTo(sampleRecipes.length));
    });
  });
}
