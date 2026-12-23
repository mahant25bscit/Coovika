import 'dart:convert';
import 'dart:io';

import 'package:cookiva/core/database/database_helper.dart';
import 'package:cookiva/data/repositories/recipe_repository.dart';
import 'package:cookiva/data/repositories/settings_repository.dart';
import 'package:cookiva/data/sources/sample_categories.dart';
import 'package:cookiva/data/sources/sample_recipes.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  group('SqliteRecipeRepository (in-memory)', () {
    late DatabaseHelper helper;
    late SqliteRecipeRepository repository;

    setUpAll(sqfliteFfiInit);

    setUp(() async {
      helper = DatabaseHelper(
        factory: databaseFactoryFfi,
        path: inMemoryDatabasePath,
      );
      repository = SqliteRecipeRepository(helper);
      await repository.initialize();
    });

    tearDown(() async {
      await helper.close();
    });

    test('seeds all bundled recipes and categories on first open', () async {
      final recipes = await repository.getRecipes();
      final categories = await repository.getCategories();

      expect(recipes, hasLength(sampleRecipes.length));
      expect(categories, hasLength(SampleCategories.all.length));
      expect(
        recipes.map((recipe) => recipe.id).toList(),
        sampleRecipes.map((recipe) => recipe.id).toList(),
      );
      expect(
        categories.map((category) => category.id).toList(),
        SampleCategories.all.map((category) => category.id).toList(),
      );
    });

    test('round-trips complete recipe data through SQLite', () async {
      final recipes = await repository.getRecipes();
      expect(recipes.first, equals(sampleRecipes.first));
      expect(recipes.last, equals(sampleRecipes.last));
    });

    test('starts with no favourites', () async {
      expect(await repository.getFavouriteIds(), isEmpty);
    });

    test('persists, updates and clears favourites', () async {
      await repository.setFavourite('gulab_jamun', true);
      await repository.setFavourite('masala_dosa', true);
      expect(
        await repository.getFavouriteIds(),
        <String>{'gulab_jamun', 'masala_dosa'},
      );

      await repository.setFavourite('gulab_jamun', false);
      expect(await repository.getFavouriteIds(), <String>{'masala_dosa'});

      await repository.clearFavourites();
      expect(await repository.getFavouriteIds(), isEmpty);
    });

    test('setting a favourite twice is idempotent', () async {
      await repository.setFavourite('masala_dosa', true);
      await repository.setFavourite('masala_dosa', true);

      expect(await repository.getFavouriteIds(), <String>{'masala_dosa'});
    });

    test('ignores unknown recipe ids without throwing', () async {
      await repository.setFavourite('not_a_recipe', true);
      await repository.setFavourite('not_a_recipe', false);

      expect(await repository.getFavouriteIds(), isEmpty);
      expect(await repository.getRecipes(), hasLength(sampleRecipes.length));
    });

    test('seeding is idempotent when initialized repeatedly', () async {
      await repository.initialize();
      await repository.initialize();

      expect(await repository.getRecipes(), hasLength(sampleRecipes.length));
      expect(
        await repository.getCategories(),
        hasLength(SampleCategories.all.length),
      );
    });
  });

  group('SqliteRecipeRepository (file backed)', () {
    late Directory tempDirectory;
    late String databasePath;

    setUpAll(sqfliteFfiInit);

    setUp(() async {
      tempDirectory = await Directory.systemTemp.createTemp('cookiva_db_test');
      databasePath = p.join(tempDirectory.path, 'cookiva_test.db');
    });

    tearDown(() async {
      if (tempDirectory.existsSync()) {
        await tempDirectory.delete(recursive: true);
      }
    });

    test('favourites survive closing and reopening the database', () async {
      final firstHelper = DatabaseHelper(
        factory: databaseFactoryFfi,
        path: databasePath,
      );
      final firstRepository = SqliteRecipeRepository(firstHelper);
      await firstRepository.initialize();
      await firstRepository.setFavourite('gulab_jamun', true);
      await firstHelper.close();

      final secondHelper = DatabaseHelper(
        factory: databaseFactoryFfi,
        path: databasePath,
      );
      final secondRepository = SqliteRecipeRepository(secondHelper);
      addTearDown(secondHelper.close);
      await secondRepository.initialize();

      expect(await secondRepository.getFavouriteIds(), <String>{'gulab_jamun'});
      expect(await secondRepository.getRecipes(), hasLength(sampleRecipes.length));
      expect(
        await secondRepository.getCategories(),
        hasLength(SampleCategories.all.length),
      );
    });
  });

  group('PreferencesRecipeRepository', () {
    late SharedPreferences preferences;
    late PreferencesRecipeRepository repository;

    Future<PreferencesRecipeRepository> createRepository() async {
      final prefs = await SharedPreferences.getInstance();
      final repo = PreferencesRecipeRepository(preferences: prefs);
      await repo.initialize();
      return repo;
    }

    setUp(() async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      preferences = await SharedPreferences.getInstance();
      repository = PreferencesRecipeRepository(preferences: preferences);
      await repository.initialize();
    });

    test('seeds the bundled catalogue and writes it to preferences', () async {
      expect(await repository.getRecipes(), equals(sampleRecipes));
      expect(await repository.getCategories(), equals(SampleCategories.all));

      final storedCatalog =
          jsonDecode(preferences.getString(PreferencesRecipeRepository.catalogKey)!)
              as List<dynamic>;
      final storedCategories = jsonDecode(
        preferences.getString(PreferencesRecipeRepository.categoriesKey)!,
      ) as List<dynamic>;
      expect(storedCatalog, hasLength(sampleRecipes.length));
      expect(storedCategories, hasLength(SampleCategories.all.length));
    });

    test('lazy-loads when getters are called before initialize', () async {
      final fresh = PreferencesRecipeRepository(preferences: preferences);
      expect(await fresh.getRecipes(), hasLength(sampleRecipes.length));
      expect(
        await fresh.getCategories(),
        hasLength(SampleCategories.all.length),
      );
      expect(await fresh.getFavouriteIds(), isEmpty);
    });

    test('persists favourites and restores them in a new instance', () async {
      await repository.setFavourite('gulab_jamun', true);
      await repository.setFavourite('masala_dosa', true);
      await repository.setFavourite('gulab_jamun', false);

      expect(await repository.getFavouriteIds(), <String>{'masala_dosa'});
      expect(
        preferences.getStringList(PreferencesRecipeRepository.favouritesKey),
        <String>['masala_dosa'],
      );

      final restored = await createRepository();
      expect(await restored.getFavouriteIds(), <String>{'masala_dosa'});
    });

    test('clearFavourites empties the stored list', () async {
      await repository.setFavourite('masala_dosa', true);
      await repository.setFavourite('gulab_jamun', true);

      await repository.clearFavourites();

      expect(await repository.getFavouriteIds(), isEmpty);
      expect(
        preferences.getStringList(PreferencesRecipeRepository.favouritesKey),
        isEmpty,
      );
    });

    test('ignores unknown recipe ids', () async {
      await repository.setFavourite('ghost_recipe', true);

      expect(await repository.getFavouriteIds(), isEmpty);
      expect(
        preferences.getStringList(PreferencesRecipeRepository.favouritesKey),
        isNull,
      );
    });

    test('filters out stored favourite ids that are not in the catalogue', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        PreferencesRecipeRepository.favouritesKey: <String>[
          'ghost_recipe',
          'gulab_jamun',
        ],
      });
      final prefs = await SharedPreferences.getInstance();
      final repo = PreferencesRecipeRepository(preferences: prefs);
      await repo.initialize();

      expect(await repo.getFavouriteIds(), <String>{'gulab_jamun'});
    });

    test('re-seeds when the stored catalogue is empty', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        PreferencesRecipeRepository.catalogKey: '[]',
      });
      final prefs = await SharedPreferences.getInstance();
      final repo = PreferencesRecipeRepository(preferences: prefs);
      await repo.initialize();

      expect(await repo.getRecipes(), hasLength(sampleRecipes.length));
    });

    test('reloads an existing stored catalogue instead of overwriting it', () async {
      await repository.setFavourite('masala_dosa', true);

      final stored = preferences.getString(PreferencesRecipeRepository.catalogKey);
      final second = PreferencesRecipeRepository(preferences: preferences);
      await second.initialize();

      expect(preferences.getString(PreferencesRecipeRepository.catalogKey), stored);
      expect(await second.getFavouriteIds(), <String>{'masala_dosa'});
    });
  });

  group('SettingsRepository', () {
    setUp(() {
      SharedPreferences.setMockInitialValues(<String, Object>{});
    });

    test('defaults to system theme when nothing is saved', () async {
      expect(await const SettingsRepository().loadThemeMode(), ThemeMode.system);
    });

    test('saves and loads each theme mode', () async {
      const repository = SettingsRepository();
      final prefs = await SharedPreferences.getInstance();

      for (final mode in ThemeMode.values) {
        await repository.saveThemeMode(mode);
        expect(await repository.loadThemeMode(), mode);
        expect(
          prefs.getString(SettingsRepository.themeModeKey),
          mode.name,
        );
      }
    });

    test('decodes stored theme preference values', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        SettingsRepository.themeModeKey: 'dark',
      });
      expect(await const SettingsRepository().loadThemeMode(), ThemeMode.dark);

      SharedPreferences.setMockInitialValues(<String, Object>{
        SettingsRepository.themeModeKey: 'light',
      });
      expect(await const SettingsRepository().loadThemeMode(), ThemeMode.light);
    });

    test('falls back to system for unknown stored values', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        SettingsRepository.themeModeKey: 'sepia',
      });
      expect(await const SettingsRepository().loadThemeMode(), ThemeMode.system);
    });
  });

  group('createDefaultRecipeRepository', () {
    test('uses the SharedPreferences fallback on web/desktop hosts', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.linux;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      SharedPreferences.setMockInitialValues(<String, Object>{});

      final repository = createDefaultRecipeRepository();

      expect(repository, isA<PreferencesRecipeRepository>());
      await repository.initialize();
      expect(await repository.getRecipes(), hasLength(sampleRecipes.length));
    });
  });
}
