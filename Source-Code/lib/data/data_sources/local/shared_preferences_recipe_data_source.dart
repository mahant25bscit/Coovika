import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../model/recipe.dart';
import 'recipe_local_data_source.dart';

class SharedPreferencesRecipeDataSource implements RecipeLocalDataSource {
  static const String storageKey = 'coovika_recipes_v1';
  static const String favoritesStorageKey = 'coovika_favorite_recipes_v1';
  static const String recentSearchesStorageKey = 'coovika_recent_searches_v1';

  @override
  Future<List<Recipe>?> readRecipes() async {
    final SharedPreferences preferences = await SharedPreferences.getInstance();
    final String? encoded = preferences.getString(storageKey);
    if (encoded == null) return null;

    final Object? decoded = jsonDecode(encoded);
    if (decoded is! List<Object?>) {
      throw const FormatException('Saved recipe data must be a JSON list.');
    }
    return List<Recipe>.unmodifiable(
      decoded.map<Recipe>((Object? entry) {
        if (entry is! Map<String, dynamic>) {
          throw const FormatException('Saved recipe entry must be an object.');
        }
        return Recipe.fromJson(Map<String, Object?>.from(entry));
      }),
    );
  }

  @override
  Future<void> writeRecipes(List<Recipe> recipes) async {
    final String encoded = jsonEncode(
      recipes.map((Recipe recipe) => recipe.toJson()).toList(growable: false),
    );
    final SharedPreferences preferences = await SharedPreferences.getInstance();
    final bool saved = await preferences.setString(storageKey, encoded);
    if (!saved) {
      throw StateError('Could not persist recipes to local storage.');
    }
  }

  @override
  Future<Set<String>> readFavoriteRecipeIds() async {
    final SharedPreferences preferences = await SharedPreferences.getInstance();
    final String? encoded = preferences.getString(favoritesStorageKey);
    if (encoded == null) return <String>{};

    final Object? decoded = jsonDecode(encoded);
    if (decoded is! List<Object?> ||
        decoded.any((Object? item) => item is! String)) {
      throw const FormatException(
        'Saved favorites must be a list of recipe IDs.',
      );
    }
    return Set<String>.unmodifiable(decoded.cast<String>());
  }

  @override
  Future<void> writeFavoriteRecipeIds(Set<String> recipeIds) async {
    final SharedPreferences preferences = await SharedPreferences.getInstance();
    final String encoded = jsonEncode(recipeIds.toList()..sort());
    final bool saved = await preferences.setString(
      favoritesStorageKey,
      encoded,
    );
    if (!saved) {
      throw StateError('Could not persist favorite recipes to local storage.');
    }
  }

  @override
  Future<List<String>> readRecentSearches() async {
    final SharedPreferences preferences = await SharedPreferences.getInstance();
    return List<String>.unmodifiable(
      preferences.getStringList(recentSearchesStorageKey) ?? <String>[],
    );
  }

  @override
  Future<void> writeRecentSearches(List<String> searches) async {
    final SharedPreferences preferences = await SharedPreferences.getInstance();
    final bool saved = await preferences.setStringList(
      recentSearchesStorageKey,
      searches,
    );
    if (!saved) {
      throw StateError('Could not persist recent searches to local storage.');
    }
  }
}
