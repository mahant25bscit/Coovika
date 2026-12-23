import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

import '../../core/database/database_helper.dart';
import '../../models/meal_plan.dart';
import '../../models/shopping_item.dart';

/// Offline storage contract for the weekly meal planner and shopping list.
///
/// Mirrors the recipe repository split: SQLite on Android/iOS and a
/// [SharedPreferences] JSON fallback on Web/desktop hosts. It never stores
/// anything outside the device.
abstract interface class PlannerRepository {
  Future<List<MealPlanEntry>> loadMealPlan();

  Future<void> saveMealPlan(List<MealPlanEntry> entries);

  Future<List<ShoppingItem>> loadShoppingItems();

  Future<void> saveShoppingItems(List<ShoppingItem> items);
}

/// SQLite-backed planner storage using the same [DatabaseHelper] as recipes.
class SqlitePlannerRepository implements PlannerRepository {
  SqlitePlannerRepository(this._helper);

  final DatabaseHelper _helper;

  @override
  Future<List<MealPlanEntry>> loadMealPlan() async {
    final db = await _helper.database;
    final rows = await db.query(
      DatabaseHelper.mealPlanTable,
      orderBy: 'plan_date ASC, slot ASC',
    );
    final entries = <MealPlanEntry>[];
    for (final row in rows) {
      final entry = MealPlanEntry.tryFromMap(row);
      if (entry != null) entries.add(entry);
    }
    return entries;
  }

  @override
  Future<void> saveMealPlan(List<MealPlanEntry> entries) async {
    final db = await _helper.database;
    await db.transaction((txn) async {
      await txn.delete(DatabaseHelper.mealPlanTable);
      final batch = txn.batch();
      for (final entry in entries) {
        batch.insert(
          DatabaseHelper.mealPlanTable,
          entry.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      await batch.commit(noResult: true);
    });
  }

  @override
  Future<List<ShoppingItem>> loadShoppingItems() async {
    final db = await _helper.database;
    final rows = await db.query(
      DatabaseHelper.shoppingListTable,
      orderBy: 'created_at ASC, rowid ASC',
    );
    final items = <ShoppingItem>[];
    for (final row in rows) {
      final item = ShoppingItem.tryFromMap(row);
      if (item != null) items.add(item);
    }
    return items;
  }

  @override
  Future<void> saveShoppingItems(List<ShoppingItem> items) async {
    final db = await _helper.database;
    await db.transaction((txn) async {
      await txn.delete(DatabaseHelper.shoppingListTable);
      final batch = txn.batch();
      for (final item in items) {
        batch.insert(
          DatabaseHelper.shoppingListTable,
          item.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      await batch.commit(noResult: true);
    });
  }
}

/// Web/desktop fallback backed by [SharedPreferences].
class PreferencesPlannerRepository implements PlannerRepository {
  PreferencesPlannerRepository({this.preferences});

  static const String mealPlanKey = 'cookiva_meal_plan_v1';
  static const String shoppingListKey = 'cookiva_shopping_list_v1';

  SharedPreferences? preferences;

  Future<SharedPreferences> _prefs() async {
    return preferences ??= await SharedPreferences.getInstance();
  }

  @override
  Future<List<MealPlanEntry>> loadMealPlan() async {
    final prefs = await _prefs();
    return _decode(
      prefs.getString(mealPlanKey),
      (json) => MealPlanEntry.tryFromJson(json),
    );
  }

  @override
  Future<void> saveMealPlan(List<MealPlanEntry> entries) async {
    final prefs = await _prefs();
    await prefs.setString(
      mealPlanKey,
      jsonEncode(entries.map((entry) => entry.toJson()).toList()),
    );
  }

  @override
  Future<List<ShoppingItem>> loadShoppingItems() async {
    final prefs = await _prefs();
    return _decode(
      prefs.getString(shoppingListKey),
      (json) => ShoppingItem.tryFromJson(json),
    );
  }

  @override
  Future<void> saveShoppingItems(List<ShoppingItem> items) async {
    final prefs = await _prefs();
    await prefs.setString(
      shoppingListKey,
      jsonEncode(items.map((item) => item.toJson()).toList()),
    );
  }

  List<T> _decode<T>(
    String? raw,
    T? Function(Map<String, dynamic> json) parser,
  ) {
    if (raw == null || raw.isEmpty) return <T>[];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return <T>[];
      final result = <T>[];
      for (final item in decoded) {
        if (item is Map) {
          final parsed = parser(Map<String, dynamic>.from(item));
          if (parsed != null) result.add(parsed);
        }
      }
      return result;
    } catch (error) {
      debugPrint('PlannerRepository decode failed: $error');
      return <T>[];
    }
  }
}

/// Selects SQLite on Android/iOS and the SharedPreferences fallback elsewhere,
/// matching [createDefaultRecipeRepository].
PlannerRepository createDefaultPlannerRepository() {
  final isMobile = !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);
  if (isMobile) {
    return SqlitePlannerRepository(DatabaseHelper.instance);
  }
  return PreferencesPlannerRepository();
}
