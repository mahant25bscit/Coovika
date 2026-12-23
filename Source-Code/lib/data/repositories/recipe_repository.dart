import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/database/database_helper.dart';
import '../../models/recipe.dart';
import '../../models/recipe_category.dart';
import '../sources/sample_categories.dart';
import '../sources/sample_recipes.dart';

/// Contract for Cookiva's offline recipe storage.
abstract interface class RecipeRepository {
  /// Prepares storage and ensures the bundled recipe catalogue is available.
  Future<void> initialize();

  Future<List<Recipe>> getRecipes();

  Future<List<RecipeCategory>> getCategories();

  Future<Set<String>> getFavouriteIds();

  Future<void> setFavourite(String recipeId, bool isFavourite);

  Future<void> clearFavourites();
}

/// SQLite-backed repository used on Android and iOS.
///
/// The bundled sample catalogue is seeded into SQLite on first launch and
/// favourites are persisted in the same row, so everything survives restarts
/// without any network connection.
class SqliteRecipeRepository implements RecipeRepository {
  SqliteRecipeRepository(this._helper);

  final DatabaseHelper _helper;

  @override
  Future<void> initialize() async {
    await _helper.database;
  }

  @override
  Future<List<Recipe>> getRecipes() async {
    final db = await _helper.database;
    final rows = await db.query(
      DatabaseHelper.recipesTable,
      orderBy: 'sort_order ASC',
    );
    return rows.map(Recipe.fromMap).toList(growable: false);
  }

  @override
  Future<List<RecipeCategory>> getCategories() async {
    final db = await _helper.database;
    final rows = await db.query(
      DatabaseHelper.categoriesTable,
      orderBy: 'sort_order ASC',
    );
    return rows.map(RecipeCategory.fromMap).toList(growable: false);
  }

  @override
  Future<Set<String>> getFavouriteIds() async {
    final db = await _helper.database;
    final rows = await db.query(
      DatabaseHelper.recipesTable,
      columns: <String>['id'],
      where: 'is_favourite = ?',
      whereArgs: <Object?>[1],
    );
    return <String>{for (final row in rows) row['id'] as String};
  }

  @override
  Future<void> setFavourite(String recipeId, bool isFavourite) async {
    final db = await _helper.database;
    await db.update(
      DatabaseHelper.recipesTable,
      <String, Object?>{'is_favourite': isFavourite ? 1 : 0},
      where: 'id = ?',
      whereArgs: <Object?>[recipeId],
    );
  }

  @override
  Future<void> clearFavourites() async {
    final db = await _helper.database;
    await db.update(
      DatabaseHelper.recipesTable,
      <String, Object?>{'is_favourite': 0},
      where: 'is_favourite = ?',
      whereArgs: <Object?>[1],
    );
  }
}

/// Offline fallback repository for Web (and desktop test hosts) backed by
/// [SharedPreferences]. It stores the catalogue as JSON plus favourite ids so
/// behaviour matches the SQLite implementation.
class PreferencesRecipeRepository implements RecipeRepository {
  PreferencesRecipeRepository({this.preferences});

  static const String catalogKey = 'cookiva_catalog_v1';
  static const String categoriesKey = 'cookiva_categories_v1';
  static const String favouritesKey = 'cookiva_favourites_v1';

  SharedPreferences? preferences;
  List<Recipe> _recipes = <Recipe>[];
  List<RecipeCategory> _categories = <RecipeCategory>[];
  Set<String> _favouriteIds = <String>{};

  Future<SharedPreferences> _prefs() async {
    return preferences ??= await SharedPreferences.getInstance();
  }

  @override
  Future<void> initialize() async {
    final prefs = await _prefs();

    final storedCatalog = prefs.getString(catalogKey);
    if (storedCatalog == null || storedCatalog.isEmpty) {
      _recipes = List<Recipe>.of(sampleRecipes);
      await prefs.setString(
        catalogKey,
        jsonEncode(_recipes.map((recipe) => recipe.toJson()).toList()),
      );
    } else {
      final decoded = jsonDecode(storedCatalog) as List<dynamic>;
      _recipes = decoded
          .map((item) => Recipe.fromJson(item as Map<String, dynamic>))
          .toList();
      if (_recipes.isEmpty) {
        _recipes = List<Recipe>.of(sampleRecipes);
        await prefs.setString(
          catalogKey,
          jsonEncode(_recipes.map((recipe) => recipe.toJson()).toList()),
        );
      }
    }

    final storedCategories = prefs.getString(categoriesKey);
    if (storedCategories == null || storedCategories.isEmpty) {
      _categories = List<RecipeCategory>.of(SampleCategories.all);
      await prefs.setString(
        categoriesKey,
        jsonEncode(
          _categories.map((category) => category.toJson()).toList(),
        ),
      );
    } else {
      final decoded = jsonDecode(storedCategories) as List<dynamic>;
      _categories = decoded
          .map((item) => RecipeCategory.fromJson(item as Map<String, dynamic>))
          .toList();
    }

    final storedFavourites = prefs.getStringList(favouritesKey) ?? <String>[];
    final validIds = <String>{for (final recipe in _recipes) recipe.id};
    _favouriteIds = storedFavourites.where(validIds.contains).toSet();
  }

  @override
  Future<List<Recipe>> getRecipes() async {
    if (_recipes.isEmpty) await initialize();
    return List<Recipe>.unmodifiable(_recipes);
  }

  @override
  Future<List<RecipeCategory>> getCategories() async {
    if (_categories.isEmpty) await initialize();
    return List<RecipeCategory>.unmodifiable(_categories);
  }

  @override
  Future<Set<String>> getFavouriteIds() async {
    if (_recipes.isEmpty) await initialize();
    return Set<String>.unmodifiable(_favouriteIds);
  }

  @override
  Future<void> setFavourite(String recipeId, bool isFavourite) async {
    if (_recipes.isEmpty) await initialize();
    if (!_recipes.any((recipe) => recipe.id == recipeId)) return;
    if (isFavourite) {
      _favouriteIds.add(recipeId);
    } else {
      _favouriteIds.remove(recipeId);
    }
    final prefs = await _prefs();
    await prefs.setStringList(favouritesKey, _favouriteIds.toList()..sort());
  }

  @override
  Future<void> clearFavourites() async {
    _favouriteIds.clear();
    final prefs = await _prefs();
    await prefs.setStringList(favouritesKey, <String>[]);
  }
}

/// Selects SQLite on Android/iOS and the SharedPreferences fallback elsewhere
/// (including Web), keeping Web builds compatible without affecting Android.
RecipeRepository createDefaultRecipeRepository() {
  final isMobile = !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);
  if (isMobile) {
    return SqliteRecipeRepository(DatabaseHelper.instance);
  }
  return PreferencesRecipeRepository();
}
