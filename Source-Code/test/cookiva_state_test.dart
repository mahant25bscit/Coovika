import 'dart:convert';

import 'package:cookiva/data/repositories/recipe_repository.dart';
import 'package:cookiva/data/repositories/settings_repository.dart';
import 'package:cookiva/data/sources/sample_categories.dart';
import 'package:cookiva/data/sources/sample_recipes.dart';
import 'package:cookiva/models/recipe.dart';
import 'package:cookiva/models/recipe_category.dart';
import 'package:cookiva/services/cookiva_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeRecipeRepository implements RecipeRepository {
  _FakeRecipeRepository({
    List<Recipe>? recipes,
    List<RecipeCategory>? categories,
    Set<String>? favourites,
  })  : recipes = recipes ?? List<Recipe>.of(sampleRecipes),
        categories = categories ?? List<RecipeCategory>.of(SampleCategories.all),
        favourites = favourites ?? <String>{};

  final List<Recipe> recipes;
  final List<RecipeCategory> categories;
  final Set<String> favourites;

  bool failInitialize = false;
  bool failWrites = false;
  int initializeCalls = 0;

  @override
  Future<void> initialize() async {
    initializeCalls++;
    if (failInitialize) throw StateError('database unavailable');
  }

  @override
  Future<List<Recipe>> getRecipes() async => List<Recipe>.of(recipes);

  @override
  Future<List<RecipeCategory>> getCategories() async =>
      List<RecipeCategory>.of(categories);

  @override
  Future<Set<String>> getFavouriteIds() async => Set<String>.of(favourites);

  @override
  Future<void> setFavourite(String recipeId, bool isFavourite) async {
    if (failWrites) throw StateError('write failed');
    if (!recipes.any((recipe) => recipe.id == recipeId)) return;
    if (isFavourite) {
      favourites.add(recipeId);
    } else {
      favourites.remove(recipeId);
    }
  }

  @override
  Future<void> clearFavourites() async {
    if (failWrites) throw StateError('write failed');
    favourites.clear();
  }
}

class _FailingSettingsRepository extends SettingsRepository {
  const _FailingSettingsRepository();

  @override
  Future<ThemeMode> loadThemeMode() async => ThemeMode.system;

  @override
  Future<void> saveThemeMode(ThemeMode mode) async {
    throw StateError('settings storage unavailable');
  }
}

Future<CookivaState> _createState({
  Map<String, Object> initialPreferences = const <String, Object>{},
}) async {
  SharedPreferences.setMockInitialValues(initialPreferences);
  final preferences = await SharedPreferences.getInstance();
  final state = CookivaState(
    recipeRepository: PreferencesRecipeRepository(preferences: preferences),
  );
  await state.initialize();
  return state;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('CookivaState.initialize', () {
    test('loads the offline catalogue and default settings', () async {
      final state = await _createState();

      expect(state.isInitialized, isTrue);
      expect(state.isLoading, isFalse);
      expect(state.hasError, isFalse);
      expect(state.recipes, hasLength(sampleRecipes.length));
      expect(state.categories, hasLength(SampleCategories.all.length));
      expect(
        state.categories.map((category) => category.sortOrder).toList(),
        List<int>.generate(SampleCategories.all.length, (index) => index),
      );
      expect(state.favouriteIds, isEmpty);
      expect(state.themeMode, ThemeMode.system);
    });

    test('tracks loading state while initializing', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final state = CookivaState(
        recipeRepository: _FakeRecipeRepository(),
        settingsRepository: const SettingsRepository(),
      );
      final observedLoading = <bool>[];
      state.addListener(() => observedLoading.add(state.isLoading));

      final future = state.initialize();
      expect(state.isLoading, isTrue);
      await future;

      expect(observedLoading.first, isTrue);
      expect(observedLoading.last, isFalse);
      expect(state.isLoading, isFalse);
    });

    test('restores saved theme and valid favourites, dropping unknown ids',
        () async {
      final state = await _createState(
        initialPreferences: <String, Object>{
          SettingsRepository.themeModeKey: 'dark',
          PreferencesRecipeRepository.favouritesKey: <String>[
            'gulab_jamun',
            'ghost_recipe',
            'masala_dosa',
          ],
        },
      );

      expect(state.themeMode, ThemeMode.dark);
      expect(state.favouriteIds, <String>{'gulab_jamun', 'masala_dosa'});
      expect(state.isFavourite('gulab_jamun'), isTrue);
      expect(state.isFavourite('ghost_recipe'), isFalse);
    });

    test('sorts categories by sort order', () async {
      final shuffled = List<RecipeCategory>.of(SampleCategories.all)
        ..sort((a, b) => b.sortOrder.compareTo(a.sortOrder));
      final state = CookivaState(
        recipeRepository: _FakeRecipeRepository(categories: shuffled),
      );
      await state.initialize();

      expect(
        state.categories.map((category) => category.id).toList(),
        SampleCategories.all.map((category) => category.id).toList(),
      );
    });

    test('surfaces a friendly error and recovers on retry', () async {
      final repository = _FakeRecipeRepository()..failInitialize = true;
      final state = CookivaState(recipeRepository: repository);

      await state.initialize();

      expect(state.hasError, isTrue);
      expect(state.errorMessage, isNotNull);
      expect(state.errorMessage, contains('offline recipe library'));
      expect(state.isInitialized, isFalse);
      expect(state.isLoading, isFalse);
      expect(state.recipes, isEmpty);

      repository.failInitialize = false;
      await state.initialize();

      expect(state.hasError, isFalse);
      expect(state.errorMessage, isNull);
      expect(state.isInitialized, isTrue);
      expect(state.recipes, hasLength(sampleRecipes.length));
      expect(repository.initializeCalls, 2);
    });

    test('ignores re-entrant calls while already loading', () async {
      final repository = _FakeRecipeRepository();
      final state = CookivaState(recipeRepository: repository);

      final first = state.initialize();
      final second = state.initialize();
      await Future.wait(<Future<void>>[first, second]);

      expect(repository.initializeCalls, 1);
      expect(state.isInitialized, isTrue);
    });

    test('keeps the recipe list immutable from the outside', () async {
      final state = await _createState();

      expect(() => state.recipes.clear(), throwsUnsupportedError);
      expect(() => state.categories.clear(), throwsUnsupportedError);
      expect(() => state.favouriteIds.add('x'), throwsUnsupportedError);
    });
  });

  group('CookivaState favourites', () {
    test('toggleFavourite adds, persists and notifies', () async {
      final state = await _createState();
      var notifications = 0;
      state.addListener(() => notifications++);

      await state.toggleFavourite('gulab_jamun');

      expect(state.isFavourite('gulab_jamun'), isTrue);
      expect(state.favouriteIds, <String>{'gulab_jamun'});
      expect(notifications, 1);

      final preferences = await SharedPreferences.getInstance();
      final reloaded = await PreferencesRecipeRepository(
        preferences: preferences,
      ).getFavouriteIds();
      expect(reloaded, <String>{'gulab_jamun'});

      await state.toggleFavourite('gulab_jamun');
      expect(state.isFavourite('gulab_jamun'), isFalse);
      expect(state.favouriteIds, isEmpty);
    });

    test('ignores unknown recipe ids', () async {
      final state = await _createState();
      var notifications = 0;
      state.addListener(() => notifications++);

      await state.toggleFavourite('ghost_recipe');

      expect(state.favouriteIds, isEmpty);
      expect(notifications, 0);
    });

    test('rolls back a favourite toggle when persistence fails', () async {
      final repository = _FakeRecipeRepository()..failWrites = true;
      final state = CookivaState(recipeRepository: repository);
      await state.initialize();

      await state.toggleFavourite('gulab_jamun');

      expect(state.isFavourite('gulab_jamun'), isFalse);
      expect(repository.favourites, isEmpty);
    });

    test('removing a favourite rolls back when persistence fails', () async {
      final repository = _FakeRecipeRepository(favourites: <String>{'masala_dosa'});
      final state = CookivaState(recipeRepository: repository);
      await state.initialize();
      repository.failWrites = true;

      await state.toggleFavourite('masala_dosa');

      expect(state.isFavourite('masala_dosa'), isTrue);
      expect(repository.favourites, <String>{'masala_dosa'});
    });

    test('clearFavourites clears everything and persists', () async {
      final state = await _createState();
      await state.toggleFavourite('masala_dosa');
      await state.toggleFavourite('gulab_jamun');

      await state.clearFavourites();

      expect(state.favouriteIds, isEmpty);
      expect(state.favouriteRecipes, isEmpty);
      final preferences = await SharedPreferences.getInstance();
      expect(
        preferences.getStringList(PreferencesRecipeRepository.favouritesKey),
        isEmpty,
      );
    });

    test('clearFavourites is a no-op when nothing is saved', () async {
      final state = await _createState();
      var notifications = 0;
      state.addListener(() => notifications++);

      await state.clearFavourites();

      expect(notifications, 0);
    });

    test('clearFavourites restores saved items when persistence fails',
        () async {
      final repository = _FakeRecipeRepository(
        favourites: <String>{'masala_dosa', 'gulab_jamun'},
      );
      final state = CookivaState(recipeRepository: repository);
      await state.initialize();
      repository.failWrites = true;

      await state.clearFavourites();

      expect(state.favouriteIds, <String>{'masala_dosa', 'gulab_jamun'});
    });
  });

  group('CookivaState theme', () {
    test('setThemeMode updates state, notifies and persists', () async {
      final state = await _createState();
      var notifications = 0;
      state.addListener(() => notifications++);

      await state.setThemeMode(ThemeMode.dark);

      expect(state.themeMode, ThemeMode.dark);
      expect(notifications, 1);
      final preferences = await SharedPreferences.getInstance();
      expect(
        preferences.getString(SettingsRepository.themeModeKey),
        'dark',
      );
      expect(await const SettingsRepository().loadThemeMode(), ThemeMode.dark);

      await state.setThemeMode(ThemeMode.dark);
      expect(notifications, 1);

      await state.setThemeMode(ThemeMode.light);
      expect(state.themeMode, ThemeMode.light);
      expect(await const SettingsRepository().loadThemeMode(), ThemeMode.light);
    });

    test('theme still updates in memory when saving preference fails',
        () async {
      final state = CookivaState(
        recipeRepository: _FakeRecipeRepository(),
        settingsRepository: const _FailingSettingsRepository(),
      );
      await state.initialize();

      await state.setThemeMode(ThemeMode.dark);

      expect(state.themeMode, ThemeMode.dark);
    });
  });

  group('CookivaState derived collections', () {
    test('recipeById returns the recipe or null', () async {
      final state = await _createState();

      expect(state.recipeById('masala_dosa')?.name, 'Masala Dosa');
      expect(state.recipeById('missing'), isNull);
    });

    test('featured and popular lists match recipe flags', () async {
      final state = await _createState();

      expect(state.featuredRecipes, isNotEmpty);
      expect(state.featuredRecipes.every((recipe) => recipe.isFeatured), isTrue);
      expect(
        state.featuredRecipes.length,
        sampleRecipes.where((recipe) => recipe.isFeatured).length,
      );

      expect(state.popularRecipes, isNotEmpty);
      expect(state.popularRecipes.every((recipe) => recipe.isPopular), isTrue);
      expect(
        state.popularRecipes.length,
        sampleRecipes.where((recipe) => recipe.isPopular).length,
      );
    });

    test('recentlyAddedRecipes returns the six newest recipes first', () async {
      final state = await _createState();
      final recent = state.recentlyAddedRecipes;

      expect(recent, hasLength(6));
      for (var i = 1; i < recent.length; i++) {
        expect(
          recent[i - 1].createdAt.isAfter(recent[i].createdAt) ||
              recent[i - 1].createdAt.isAtSameMomentAs(recent[i].createdAt),
          isTrue,
        );
      }
      final newest = List<Recipe>.of(sampleRecipes)
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      expect(
        recent.map((recipe) => recipe.id).toList(),
        newest.take(6).map((recipe) => recipe.id).toList(),
      );
    });

    test('favouriteRecipes returns saved recipes newest first', () async {
      final state = await _createState();
      final byNewest = List<Recipe>.of(sampleRecipes)
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      final older = byNewest.last.id;
      final newer = byNewest.first.id;

      await state.toggleFavourite(older);
      await state.toggleFavourite(newer);

      expect(
        state.favouriteRecipes.map((recipe) => recipe.id).toList(),
        <String>[newer, older],
      );
      expect(state.favouriteRecipes.every((r) => state.isFavourite(r.id)), isTrue);
    });

    test('category helpers handle courses and dietary categories', () async {
      final state = await _createState();

      expect(
        state.recipesForCategory(SampleCategories.vegetarian).every((r) => r.isVegetarian),
        isTrue,
      );
      expect(
        state.recipesForCategory(SampleCategories.nonVegetarian)
            .every((r) => !r.isVegetarian),
        isTrue,
      );
      expect(
        state.recipeCountForCategory(SampleCategories.vegetarian),
        state.vegetarianCount,
      );
      expect(
        state.recipeCountForCategory(SampleCategories.nonVegetarian),
        state.nonVegetarianCount,
      );
      expect(state.vegetarianCount + state.nonVegetarianCount, state.recipes.length);
      expect(state.vegetarianCount, greaterThan(0));
      expect(state.nonVegetarianCount, greaterThan(0));
      expect(
        state.recipeCountForCategory(SampleCategories.breakfast),
        state.recipesForCategory(SampleCategories.breakfast).length,
      );
    });

    test('region helpers expose distinct sorted regions and their recipes',
        () async {
      final state = await _createState();

      expect(state.regions, equals(<String>[...state.regions]..sort()));
      expect(state.regions.toSet(), hasLength(state.regions.length));
      for (final region in state.regions) {
        final recipes = state.recipesForRegion(region);
        expect(recipes, isNotEmpty, reason: region);
        expect(recipes.every((recipe) => recipe.region == region), isTrue);
      }
    });
  });

  test('reloading from SharedPreferences restores favourites and theme',
      () async {
    final state = await _createState();
    await state.toggleFavourite('gulab_jamun');
    await state.setThemeMode(ThemeMode.dark);

    final preferences = await SharedPreferences.getInstance();
    final restored = CookivaState(
      recipeRepository: PreferencesRecipeRepository(preferences: preferences),
    );
    await restored.initialize();

    expect(restored.favouriteIds, <String>{'gulab_jamun'});
    expect(restored.themeMode, ThemeMode.dark);
    expect(restored.recipes, hasLength(sampleRecipes.length));
  });

  test('stored preferences JSON stays valid after favourites change', () async {
    final state = await _createState();
    await state.toggleFavourite('masala_dosa');

    final preferences = await SharedPreferences.getInstance();
    final raw = preferences.getString(PreferencesRecipeRepository.catalogKey);
    expect(jsonDecode(raw!), hasLength(sampleRecipes.length));
  });
}
