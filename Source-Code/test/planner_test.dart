import 'dart:convert';
import 'dart:io';

import 'package:cookiva/core/database/database_helper.dart';
import 'package:cookiva/data/repositories/planner_repository.dart';
import 'package:cookiva/data/repositories/recipe_repository.dart';
import 'package:cookiva/data/sources/sample_categories.dart';
import 'package:cookiva/data/sources/sample_recipes.dart';
import 'package:cookiva/models/meal_plan.dart';
import 'package:cookiva/models/recipe.dart';
import 'package:cookiva/models/recipe_category.dart';
import 'package:cookiva/models/shopping_item.dart';
import 'package:cookiva/services/cookiva_state.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _FakeRecipeRepository implements RecipeRepository {
  _FakeRecipeRepository({List<Recipe>? recipes})
      : recipes = recipes ?? List<Recipe>.of(sampleRecipes);

  final List<Recipe> recipes;
  final Set<String> favourites = <String>{};

  @override
  Future<void> initialize() async {}

  @override
  Future<List<Recipe>> getRecipes() async => List<Recipe>.of(recipes);

  @override
  Future<List<RecipeCategory>> getCategories() async =>
      List<RecipeCategory>.of(SampleCategories.all);

  @override
  Future<Set<String>> getFavouriteIds() async => Set<String>.of(favourites);

  @override
  Future<void> setFavourite(String recipeId, bool isFavourite) async {
    if (isFavourite) {
      favourites.add(recipeId);
    } else {
      favourites.remove(recipeId);
    }
  }

  @override
  Future<void> clearFavourites() async => favourites.clear();
}

class _MemoryPlannerRepository implements PlannerRepository {
  _MemoryPlannerRepository({
    List<MealPlanEntry>? mealPlan,
    List<ShoppingItem>? shoppingItems,
  })  : mealPlan = mealPlan ?? <MealPlanEntry>[],
        shoppingItems = shoppingItems ?? <ShoppingItem>[];

  List<MealPlanEntry> mealPlan;
  List<ShoppingItem> shoppingItems;
  bool failLoad = false;
  bool failSave = false;
  int mealPlanSaves = 0;
  int shoppingSaves = 0;

  @override
  Future<List<MealPlanEntry>> loadMealPlan() async {
    if (failLoad) throw StateError('load failed');
    return List<MealPlanEntry>.of(mealPlan);
  }

  @override
  Future<void> saveMealPlan(List<MealPlanEntry> entries) async {
    if (failSave) throw StateError('save failed');
    mealPlanSaves++;
    mealPlan = List<MealPlanEntry>.of(entries);
  }

  @override
  Future<List<ShoppingItem>> loadShoppingItems() async {
    if (failLoad) throw StateError('load failed');
    return List<ShoppingItem>.of(shoppingItems);
  }

  @override
  Future<void> saveShoppingItems(List<ShoppingItem> items) async {
    if (failSave) throw StateError('save failed');
    shoppingSaves++;
    shoppingItems = List<ShoppingItem>.of(items);
  }
}

MealPlanEntry _entry(DateTime date, MealSlot slot, String recipeId) {
  return MealPlanEntry(date: date, slot: slot, recipeId: recipeId);
}

Future<CookivaState> _stateWith(_MemoryPlannerRepository planner) async {
  final state = CookivaState(
    recipeRepository: _FakeRecipeRepository(),
    plannerRepository: planner,
  );
  await state.initialize();
  return state;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('MealPlanDate', () {
    test('weeks start on Monday and include seven days', () {
      expect(MealPlanDate.weekStart(DateTime(2026, 12, 16)),
          DateTime(2026, 12, 14));
      expect(MealPlanDate.weekStart(DateTime(2026, 12, 14)),
          DateTime(2026, 12, 14));
      // Sunday belongs to the week starting the previous Monday.
      expect(MealPlanDate.weekStart(DateTime(2026, 12, 20)),
          DateTime(2026, 12, 14));
      expect(MealPlanDate.weekStart(DateTime(2027, 1, 1)),
          DateTime(2026, 12, 28));

      final days = MealPlanDate.weekDays(DateTime(2026, 12, 16));
      expect(days, hasLength(7));
      expect(days.first, DateTime(2026, 12, 14));
      expect(days.last, DateTime(2026, 12, 20));
      expect(days.map((day) => day.weekday).toList(),
          <int>[1, 2, 3, 4, 5, 6, 7]);
    });

    test('keys use local calendar dates and reject invalid values', () {
      expect(MealPlanDate.key(DateTime(2026, 12, 7, 23, 59)), '2026-12-07');
      expect(MealPlanDate.tryParseKey('2026-12-07'), DateTime(2026, 12, 7));
      expect(MealPlanDate.tryParseKey('2026-02-30'), isNull);
      expect(MealPlanDate.tryParseKey('2026-13-01'), isNull);
      expect(MealPlanDate.tryParseKey('07-12-2026'), isNull);
      expect(MealPlanDate.tryParseKey(''), isNull);
      expect(MealPlanDate.tryParseKey(null), isNull);
    });

    test('formats week ranges across months and years', () {
      expect(MealPlanDate.formatWeekRange(DateTime(2026, 12, 9)),
          '7 – 13 Dec 2026');
      expect(MealPlanDate.formatWeekRange(DateTime(2026, 12, 2)),
          '30 Nov – 6 Dec 2026');
      expect(MealPlanDate.formatWeekRange(DateTime(2026, 12, 30)),
          '28 Dec 2026 – 3 Jan 2027');
    });

    test('formats short and long day labels', () {
      expect(MealPlanDate.formatDayShort(DateTime(2026, 12, 7)),
          'Mon, 7 Dec');
      expect(MealPlanDate.formatDayLong(DateTime(2026, 12, 7)),
          'Monday, 7 December 2026');
    });
  });

  group('MealPlanEntry serialization', () {
    final entry = MealPlanEntry(
      date: DateTime(2026, 12, 14, 18, 30),
      slot: MealSlot.dinner,
      recipeId: 'masala_dosa',
    );

    test('strips time, builds stable ids and compares by value', () {
      expect(entry.date, DateTime(2026, 12, 14));
      expect(entry.dateKey, '2026-12-14');
      expect(entry.id, '2026-12-14|dinner');
      expect(entry.isFor(DateTime(2026, 12, 14, 9), MealSlot.dinner), isTrue);
      expect(entry.isFor(DateTime(2026, 12, 15), MealSlot.dinner), isFalse);
      expect(entry.isFor(DateTime(2026, 12, 14), MealSlot.lunch), isFalse);
      expect(
        entry.copyWith(slot: MealSlot.lunch).id,
        '2026-12-14|lunch',
      );
      expect(
        entry,
        MealPlanEntry(
          date: DateTime(2026, 12, 14),
          slot: MealSlot.dinner,
          recipeId: 'masala_dosa',
        ),
      );
    });

    test('round-trips JSON and SQLite maps', () {
      final fromJson = MealPlanEntry.tryFromJson(entry.toJson());
      expect(fromJson, entry);
      final fromMap = MealPlanEntry.tryFromMap(entry.toMap());
      expect(fromMap, entry);
    });

    test('rejects malformed entries', () {
      expect(MealPlanEntry.tryFromJson(<String, dynamic>{}), isNull);
      expect(
        MealPlanEntry.tryFromJson(<String, dynamic>{
          'date': 'bad',
          'slot': 'lunch',
          'recipeId': 'x',
        }),
        isNull,
      );
      expect(
        MealPlanEntry.tryFromJson(<String, dynamic>{
          'date': '2026-12-14',
          'slot': 'brunch',
          'recipeId': 'x',
        }),
        isNull,
      );
      expect(
        MealPlanEntry.tryFromJson(<String, dynamic>{
          'date': '2026-12-14',
          'slot': 'lunch',
          'recipeId': '',
        }),
        isNull,
      );
      expect(MealPlanEntry.tryFromMap(<String, Object?>{}), isNull);
    });
  });

  group('ShoppingItem serialization', () {
    test('round-trips JSON and SQLite maps', () {
      const item = ShoppingItem(
        id: 'auto:count:cup:milk',
        text: '2 cups milk',
        category: ShoppingCategory.dairy,
        source: ShoppingItemSource.planned,
        autoKey: 'count:cup:milk',
        isChecked: true,
        createdAt: 4,
      );

      expect(ShoppingItem.tryFromJson(item.toJson()), item);
      expect(ShoppingItem.tryFromMap(item.toMap()), item);
      expect(item.isManual, isFalse);
      expect(
        item.copyWith(source: ShoppingItemSource.manual, isChecked: false)
            .isManual,
        isTrue,
      );
    });

    test('rejects malformed items and falls back safely', () {
      expect(ShoppingItem.tryFromJson(<String, dynamic>{}), isNull);
      expect(ShoppingItem.tryFromMap(<String, Object?>{}), isNull);
      expect(
        ShoppingItem.tryFromMap(<String, Object?>{
          'id': 'manual:1',
          'text': 'Mangoes',
          'category': 'unknown',
          'source': 'weird',
          'is_checked': 1,
          'created_at': 3,
        }),
        const ShoppingItem(
          id: 'manual:1',
          text: 'Mangoes',
          category: ShoppingCategory.other,
          source: ShoppingItemSource.planned,
          isChecked: true,
          createdAt: 3,
        ),
      );
    });

    test('enum helpers fall back to other/planned', () {
      expect(ShoppingCategory.fromId('dairy'), ShoppingCategory.dairy);
      expect(ShoppingCategory.fromId('nope'), ShoppingCategory.other);
      expect(ShoppingItemSource.fromId('manual'), ShoppingItemSource.manual);
      expect(ShoppingItemSource.fromId(null), ShoppingItemSource.planned);
      expect(MealSlot.fromId('snacks'), MealSlot.snacks);
      expect(MealSlot.fromId(null), isNull);
    });
  });

  group('PreferencesPlannerRepository', () {
    test('persists and reloads a meal plan and shopping list', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final prefs = await SharedPreferences.getInstance();
      final repository = PreferencesPlannerRepository(preferences: prefs);

      final entries = <MealPlanEntry>[
        _entry(DateTime(2026, 12, 14), MealSlot.breakfast, 'masala_dosa'),
        _entry(DateTime(2026, 12, 15), MealSlot.dinner, 'idli_sambar'),
      ];
      const items = <ShoppingItem>[
        ShoppingItem(
          id: 'auto:count:cup:milk',
          text: '2 cups milk',
          category: ShoppingCategory.dairy,
          source: ShoppingItemSource.planned,
          autoKey: 'count:cup:milk',
          isChecked: true,
          createdAt: 1,
        ),
        ShoppingItem(
          id: 'manual:1',
          text: 'Mangoes',
          category: ShoppingCategory.fruits,
          source: ShoppingItemSource.manual,
          createdAt: 2,
        ),
      ];

      await repository.saveMealPlan(entries);
      await repository.saveShoppingItems(items);

      final reloaded = PreferencesPlannerRepository(preferences: prefs);
      expect(await reloaded.loadMealPlan(), entries);
      expect(await reloaded.loadShoppingItems(), items);
    });

    test('returns empty lists for missing or corrupt JSON', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        PreferencesPlannerRepository.mealPlanKey: '{broken',
        PreferencesPlannerRepository.shoppingListKey: '{"not":"a list"}',
      });
      final prefs = await SharedPreferences.getInstance();
      final repository = PreferencesPlannerRepository(preferences: prefs);

      expect(await repository.loadMealPlan(), isEmpty);
      expect(await repository.loadShoppingItems(), isEmpty);
    });

    test('skips malformed entries while keeping valid ones', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        PreferencesPlannerRepository.mealPlanKey: jsonEncode(<dynamic>[
          <String, dynamic>{
            'date': '2026-12-14',
            'slot': 'lunch',
            'recipeId': 'masala_dosa',
          },
          <String, dynamic>{'date': 'bad'},
          'not-a-map',
        ]),
        PreferencesPlannerRepository.shoppingListKey: jsonEncode(<dynamic>[
          <String, dynamic>{
            'id': 'manual:1',
            'text': 'Mangoes',
            'category': 'fruits',
            'source': 'manual',
          },
          <String, dynamic>{'id': '', 'text': 'Broken'},
        ]),
      });
      final prefs = await SharedPreferences.getInstance();
      final repository = PreferencesPlannerRepository(preferences: prefs);

      final plan = await repository.loadMealPlan();
      expect(plan, hasLength(1));
      expect(plan.single.recipeId, 'masala_dosa');
      final items = await repository.loadShoppingItems();
      expect(items, hasLength(1));
      expect(items.single.text, 'Mangoes');
    });
  });

  group('SQLite planner storage and v1 → v2 migration', () {
    setUpAll(sqfliteFfiInit);

    test('fresh database has v2 planner tables and round-trips data',
        () async {
      final helper = DatabaseHelper(
        factory: databaseFactoryFfi,
        path: inMemoryDatabasePath,
      );
      addTearDown(helper.close);
      final repository = SqlitePlannerRepository(helper);

      final db = await helper.database;
      expect(await db.getVersion(), 2);
      final tables = await db.rawQuery(
        "SELECT name FROM sqlite_master WHERE type = 'table'",
      );
      final names = tables.map((row) => row['name']).toSet();
      expect(names, contains(DatabaseHelper.mealPlanTable));
      expect(names, contains(DatabaseHelper.shoppingListTable));

      final entries = <MealPlanEntry>[
        _entry(DateTime(2026, 12, 14), MealSlot.breakfast, 'masala_dosa'),
        _entry(DateTime(2026, 12, 14), MealSlot.lunch, 'idli_sambar'),
      ];
      await repository.saveMealPlan(entries);
      expect(await repository.loadMealPlan(), entries);

      // Saving replaces the previous plan rather than appending.
      final replacement = <MealPlanEntry>[
        _entry(DateTime(2026, 12, 15), MealSlot.dinner, 'gulab_jamun'),
      ];
      await repository.saveMealPlan(replacement);
      expect(await repository.loadMealPlan(), replacement);

      const items = <ShoppingItem>[
        ShoppingItem(
          id: 'manual:1',
          text: 'Mangoes',
          category: ShoppingCategory.fruits,
          source: ShoppingItemSource.manual,
          isChecked: true,
          createdAt: 7,
        ),
      ];
      await repository.saveShoppingItems(items);
      expect(await repository.loadShoppingItems(), items);
    });

    test('upgrades a version 1 database without losing favourites', () async {
      final tempDirectory = await Directory.systemTemp.createTemp('cookiva_v1');
      final dbPath = p.join(tempDirectory.path, 'cookiva.db');
      addTearDown(() async {
        if (tempDirectory.existsSync()) {
          await tempDirectory.delete(recursive: true);
        }
      });

      // Build a realistic version-1 database: no planner tables and no
      // step_timers column, with a favourite and a customised note.
      final v1 = await databaseFactoryFfi.openDatabase(
        dbPath,
        options: OpenDatabaseOptions(
          version: 1,
          onCreate: (db, version) async {
            await db.execute('''
              CREATE TABLE categories (
                id TEXT PRIMARY KEY,
                name TEXT NOT NULL,
                description TEXT NOT NULL,
                image TEXT NOT NULL,
                icon_key TEXT NOT NULL,
                sort_order INTEGER NOT NULL DEFAULT 0
              )
            ''');
            await db.execute('''
              CREATE TABLE recipes (
                id TEXT PRIMARY KEY,
                name TEXT NOT NULL,
                description TEXT NOT NULL,
                image TEXT NOT NULL,
                category TEXT NOT NULL,
                region TEXT NOT NULL,
                cultural_origin TEXT NOT NULL,
                preparation_time INTEGER NOT NULL,
                cooking_time INTEGER NOT NULL,
                servings INTEGER NOT NULL,
                ingredients TEXT NOT NULL,
                instructions TEXT NOT NULL,
                cooking_tips TEXT NOT NULL,
                is_vegetarian INTEGER NOT NULL DEFAULT 0,
                is_featured INTEGER NOT NULL DEFAULT 0,
                is_popular INTEGER NOT NULL DEFAULT 0,
                created_at TEXT NOT NULL,
                is_favourite INTEGER NOT NULL DEFAULT 0,
                sort_order INTEGER NOT NULL DEFAULT 0
              )
            ''');
            await db.insert('recipes', <String, Object?>{
              'id': 'masala_dosa',
              'name': 'My family Masala Dosa',
              'description': 'Saved version 1 note',
              'image': 'assets/images/recipes/masala_dosa.png',
              'category': 'breakfast',
              'region': 'Karnataka',
              'cultural_origin': 'Custom version 1 origin note',
              'preparation_time': 20,
              'cooking_time': 20,
              'servings': 3,
              'ingredients': jsonEncode(<String>['1 cup parboiled rice']),
              'instructions': jsonEncode(<String>['Cook.']),
              'cooking_tips': jsonEncode(<String>[]),
              'is_vegetarian': 1,
              'is_featured': 1,
              'is_popular': 1,
              'created_at': '2026-11-01T00:00:00.000Z',
              'is_favourite': 1,
              'sort_order': 0,
            });
          },
        ),
      );
      expect(await v1.getVersion(), 1);
      await v1.close();

      final helper = DatabaseHelper(factory: databaseFactoryFfi, path: dbPath);
      addTearDown(helper.close);
      final db = await helper.database;

      expect(await db.getVersion(), 2);

      final tableNames = (await db.rawQuery(
        "SELECT name FROM sqlite_master WHERE type = 'table'",
      ))
          .map((row) => row['name'])
          .toSet();
      expect(tableNames, contains(DatabaseHelper.mealPlanTable));
      expect(tableNames, contains(DatabaseHelper.shoppingListTable));

      final columnNames = (await db.rawQuery('PRAGMA table_info(recipes)'))
          .map((row) => row['name'])
          .toSet();
      expect(columnNames, contains('step_timers'));

      final rows = await db.query('recipes', where: 'id = ?', whereArgs: <Object?>['masala_dosa']);
      expect(rows, hasLength(1));
      final row = rows.single;
      expect(row['name'], 'My family Masala Dosa');
      expect(row['cultural_origin'], 'Custom version 1 origin note');
      expect(row['is_favourite'], 1);
      final timers = jsonDecode(row['step_timers']! as String) as Map;
      expect(timers['4'], 3);

      // Existing favourites survive and the new planner tables are usable.
      final recipeRepo = SqliteRecipeRepository(helper);
      expect(await recipeRepo.getFavouriteIds(), <String>{'masala_dosa'});

      final plannerRepo = SqlitePlannerRepository(helper);
      final entry = _entry(DateTime(2026, 12, 14), MealSlot.lunch, 'masala_dosa');
      await plannerRepo.saveMealPlan(<MealPlanEntry>[entry]);
      expect(await plannerRepo.loadMealPlan(), <MealPlanEntry>[entry]);

      // Categories self-heal for the upgraded install.
      final categoryRows =
          await db.rawQuery('SELECT COUNT(*) AS total FROM categories');
      expect(categoryRows.single['total'], SampleCategories.all.length);

      // The upgraded recipe row still preserves the custom note, and its
      // newly backfilled timers decode into the recipe model.
      final loaded = await recipeRepo.getRecipes();
      expect(loaded, hasLength(1));
      expect(loaded.single.name, 'My family Masala Dosa');
      expect(loaded.single.timerMinutesForStep(4), 3);
    });
  });

  group('CookivaState planner and shopping list', () {
    late DateTime day;

    setUp(() {
      day = DateTime(2026, 12, 16);
    });

    test('loads valid planner data and filters unknown recipe ids', () async {
      final planner = _MemoryPlannerRepository(
        mealPlan: <MealPlanEntry>[
          _entry(DateTime(2026, 12, 16), MealSlot.dinner, 'masala_dosa'),
          _entry(DateTime(2026, 12, 16), MealSlot.lunch, 'ghost'),
        ],
        shoppingItems: const <ShoppingItem>[
          ShoppingItem(
            id: 'manual:1',
            text: 'Mangoes',
            category: ShoppingCategory.fruits,
            source: ShoppingItemSource.manual,
          ),
        ],
      );
      final state = await _stateWith(planner);

      expect(state.isInitialized, isTrue);
      expect(state.mealPlan, hasLength(1));
      expect(state.mealPlan.single.recipeId, 'masala_dosa');
      expect(state.shoppingItems.single.text, 'Mangoes');
    });

    test('a planner load failure never blocks the recipe library', () async {
      final planner = _MemoryPlannerRepository()..failLoad = true;
      final state = await _stateWith(planner);

      expect(state.isInitialized, isTrue);
      expect(state.hasError, isFalse);
      expect(state.recipes, hasLength(sampleRecipes.length));
      expect(state.mealPlan, isEmpty);
      expect(state.shoppingItems, isEmpty);
    });

    test('planMeal stores one recipe per slot, replaces and ignores unknown',
        () async {
      final planner = _MemoryPlannerRepository();
      final state = await _stateWith(planner);

      await state.planMeal(
        _entry(day, MealSlot.breakfast, 'masala_dosa'),
      );
      expect(state.mealEntryFor(day, MealSlot.breakfast)?.recipeId,
          'masala_dosa');
      expect(state.plannedMealCount, 1);
      expect(planner.mealPlan, hasLength(1));

      await state.planMeal(
        _entry(day, MealSlot.breakfast, 'idli_sambar'),
      );
      expect(state.plannedMealCount, 1);
      expect(state.mealEntryFor(day, MealSlot.breakfast)?.recipeId,
          'idli_sambar');

      // Re-planning the same recipe in the same slot is a no-op.
      final savesBefore = planner.mealPlanSaves;
      await state.planMeal(
        _entry(day, MealSlot.breakfast, 'idli_sambar'),
      );
      expect(planner.mealPlanSaves, savesBefore);

      // Unknown recipes are ignored.
      await state.planMeal(
        _entry(day, MealSlot.lunch, 'does_not_exist'),
      );
      expect(state.plannedMealCount, 1);

      // Entries for a day are sorted by slot order.
      await state.planMeal(_entry(day, MealSlot.snacks, 'gulab_jamun'));
      await state.planMeal(_entry(day, MealSlot.lunch, 'masala_dosa'));
      expect(
        state.entriesForDate(day).map((entry) => entry.slot).toList(),
        <MealSlot>[MealSlot.breakfast, MealSlot.lunch, MealSlot.snacks],
      );
    });

    test('entries sort by date and slot and removeMeal removes a slot',
        () async {
      final planner = _MemoryPlannerRepository();
      final state = await _stateWith(planner);

      await state.planMeal(_entry(DateTime(2026, 12, 17), MealSlot.lunch, 'masala_dosa'));
      await state.planMeal(_entry(DateTime(2026, 12, 16), MealSlot.dinner, 'gulab_jamun'));
      await state.planMeal(_entry(DateTime(2026, 12, 16), MealSlot.breakfast, 'idli_sambar'));

      expect(
        state.mealPlan.map((entry) => entry.id).toList(),
        <String>[
          '2026-12-16|breakfast',
          '2026-12-16|dinner',
          '2026-12-17|lunch',
        ],
      );

      await state.removeMeal(DateTime(2026, 12, 16), MealSlot.dinner);
      expect(state.plannedMealCount, 2);
      expect(state.mealEntryFor(DateTime(2026, 12, 16), MealSlot.dinner),
          isNull);
      // Removing a missing slot is a safe no-op.
      final saves = planner.mealPlanSaves;
      await state.removeMeal(DateTime(2026, 12, 20), MealSlot.dinner);
      expect(planner.mealPlanSaves, saves);
    });

    test('mealsPlannedForWeek counts Monday-start weeks only', () async {
      final planner = _MemoryPlannerRepository();
      final state = await _stateWith(planner);

      await state.planMeal(_entry(DateTime(2026, 12, 13), MealSlot.lunch, 'masala_dosa'));
      await state.planMeal(_entry(DateTime(2026, 12, 14), MealSlot.lunch, 'masala_dosa'));
      await state.planMeal(_entry(DateTime(2026, 12, 20), MealSlot.dinner, 'idli_sambar'));
      await state.planMeal(_entry(DateTime(2026, 12, 21), MealSlot.lunch, 'kanda_poha'));

      expect(state.mealsPlannedForWeek(DateTime(2026, 12, 16)), 2);
      expect(state.mealsPlannedForWeek(DateTime(2026, 12, 14)), 2);
      expect(state.mealsPlannedForWeek(DateTime(2026, 12, 20)), 2);
      expect(state.mealsPlannedForWeek(DateTime(2026, 12, 21)), 1);
      expect(state.mealsPlannedForWeek(DateTime(2026, 12, 13)), 1);
    });

    test('optimistic plan, remove and shopping writes roll back on failure',
        () async {
      final planner = _MemoryPlannerRepository();
      final state = await _stateWith(planner);

      planner.failSave = true;
      await state.planMeal(_entry(day, MealSlot.lunch, 'masala_dosa'));
      expect(state.mealPlan, isEmpty);

      planner.failSave = false;
      await state.planMeal(_entry(day, MealSlot.lunch, 'masala_dosa'));
      final savedPlan = List<MealPlanEntry>.of(planner.mealPlan);

      planner.failSave = true;
      await state.removeMeal(day, MealSlot.lunch);
      expect(state.mealPlan, savedPlan);

      await state.addManualShoppingItem('Mangoes');
      expect(state.shoppingItems, isEmpty);

      // Seed an item successfully, then fail each shopping mutation.
      planner.failSave = false;
      await state.addManualShoppingItem('Mangoes');
      expect(state.shoppingItems, hasLength(1));
      final itemId = state.shoppingItems.single.id;

      planner.failSave = true;
      await state.toggleShoppingItem(itemId);
      expect(state.shoppingItems.single.isChecked, isFalse);

      await state.removeShoppingItem(itemId);
      expect(state.shoppingItems, hasLength(1));

      await state.regenerateShoppingList();
      expect(state.shoppingItems, hasLength(1));

      planner.failSave = false;
      await state.toggleShoppingItem(itemId);
      expect(state.shoppingItems.single.isChecked, isTrue);
      planner.failSave = true;
      await state.clearCheckedShoppingItems();
      expect(state.shoppingItems, hasLength(1));
      expect(state.shoppingItems.single.isChecked, isTrue);
    });

    test('auto-generates once on first open when plan exists and list is empty',
        () async {
      final planner = _MemoryPlannerRepository(
        mealPlan: <MealPlanEntry>[
          _entry(DateTime(2026, 12, 16), MealSlot.lunch, 'masala_dosa'),
        ],
      );
      final state = await _stateWith(planner);

      expect(state.shoppingItems, isEmpty);
      await state.ensureShoppingListAutoGenerated();
      expect(state.shoppingItems, isNotEmpty);
      expect(planner.shoppingItems, isNotEmpty);
      final generatedId = state.shoppingItems.first.id;

      // Emptying the list in the same session must not trigger regeneration.
      final ids = state.shoppingItems.map((item) => item.id).toList();
      expect(ids, contains(generatedId));
      for (final id in ids) {
        await state.removeShoppingItem(id);
      }
      expect(state.shoppingItems, isEmpty);
      await state.ensureShoppingListAutoGenerated();
      expect(state.shoppingItems, isEmpty);
    });

    test('auto-generation does nothing when plan or list is already set',
        () async {
      final emptyPlanner = _MemoryPlannerRepository();
      final emptyState = await _stateWith(emptyPlanner);
      await emptyState.ensureShoppingListAutoGenerated();
      expect(emptyState.shoppingItems, isEmpty);
      expect(emptyPlanner.shoppingSaves, 0);

      const existingItem = ShoppingItem(
        id: 'manual:1',
        text: 'Batteries',
        category: ShoppingCategory.other,
        source: ShoppingItemSource.manual,
      );
      final populatedPlanner = _MemoryPlannerRepository(
        mealPlan: <MealPlanEntry>[
          _entry(DateTime(2026, 12, 16), MealSlot.lunch, 'masala_dosa'),
        ],
        shoppingItems: const <ShoppingItem>[existingItem],
      );
      final populatedState = await _stateWith(populatedPlanner);
      await populatedState.ensureShoppingListAutoGenerated();
      expect(populatedState.shoppingItems, <ShoppingItem>[existingItem]);
      expect(populatedPlanner.shoppingSaves, 0);
    });

    test('regenerate merges auto items and preserves manual and checked',
        () async {
      final planner = _MemoryPlannerRepository();
      final state = await _stateWith(planner);

      await state.planMeal(_entry(day, MealSlot.lunch, 'masala_dosa'));
      await state.regenerateShoppingList();
      expect(
        state.shoppingItems.any((item) => item.id == 'auto:text:salt to taste'),
        isTrue,
      );

      // Check an auto item and add a manual one.
      await state.toggleShoppingItem('auto:text:salt to taste');
      expect(
        state.shoppingItems
            .firstWhere((item) => item.id == 'auto:text:salt to taste')
            .isChecked,
        isTrue,
      );
      await state.addManualShoppingItem('  Mangoes   to buy ');
      final manual = state.shoppingItems.firstWhere((item) => item.isManual);
      expect(manual.text, 'Mangoes to buy');
      expect(manual.category, ShoppingCategory.fruits);

      // Plan a second recipe and regenerate: old checks survive.
      await state.planMeal(_entry(day, MealSlot.dinner, 'kanda_poha'));
      await state.regenerateShoppingList();
      expect(
        state.shoppingItems
            .firstWhere((item) => item.id == 'auto:text:salt to taste')
            .isChecked,
        isTrue,
      );
      expect(
        state.shoppingItems
            .firstWhere((item) => item.id == 'auto:text:salt to taste')
            .text,
        'Salt to taste × 2',
      );
      expect(state.shoppingItems.any((item) => item.isManual), isTrue);

      // Remove the second meal and regenerate: its auto items disappear.
      await state.removeMeal(day, MealSlot.dinner);
      await state.regenerateShoppingList();
      expect(
        state.shoppingItems
            .firstWhere((item) => item.id == 'auto:text:salt to taste')
            .text,
        'Salt to taste',
      );
      expect(state.shoppingItems.any((item) => item.isManual), isTrue);
      expect(
        state.shoppingItems.any((item) => item.autoKey?.contains('kanda') ?? false),
        isFalse,
      );
      // No kanda-specific raw lines remain after the meal is removed.
      expect(
        state.shoppingItems.any(
          (item) => item.autoKey == 'raw:kanda_poha:13',
        ),
        isFalse,
      );
    });

    test('add, toggle, remove and clear-checked shopping actions', () async {
      final planner = _MemoryPlannerRepository();
      final state = await _stateWith(planner);

      await state.addManualShoppingItem('   ');
      expect(state.shoppingItems, isEmpty);

      await state.addManualShoppingItem('Mangoes');
      await state.addManualShoppingItem('Yoga mat');
      expect(state.shoppingItems, hasLength(2));
      expect(state.pendingShoppingCount, 2);
      expect(state.checkedShoppingCount, 0);

      final mango = state.shoppingItems.first;
      final mat = state.shoppingItems.last;
      await state.toggleShoppingItem(mango.id);
      expect(state.checkedShoppingCount, 1);
      expect(state.pendingShoppingCount, 1);

      await state.removeShoppingItem(mat.id);
      expect(state.shoppingItems.map((item) => item.id), <String>[mango.id]);
      await state.removeShoppingItem('missing');
      expect(state.shoppingItems, hasLength(1));

      await state.clearCheckedShoppingItems();
      expect(state.shoppingItems, isEmpty);
      // Clearing when nothing is checked is a no-op.
      final saves = planner.shoppingSaves;
      await state.clearCheckedShoppingItems();
      expect(planner.shoppingSaves, saves);
    });

    test('heritage stories derive from bundled cultural origin notes', () {
      final state = CookivaState(
        recipeRepository: _FakeRecipeRepository(),
        plannerRepository: _MemoryPlannerRepository(),
      );
      // Heritage comes from the loaded recipes, so initialize synchronously
      // isn't possible; resolve lists directly after a real init.
      return state.initialize().then((_) {
        final stories = state.heritageStories;
        expect(stories, hasLength(state.regions.length));
        expect(stories, hasLength(14));
        for (final story in stories) {
          final recipes = state.recipesForRegion(story.region);
          expect(story.chapters, hasLength(recipes.length));
          for (final chapter in story.chapters) {
            final recipe = state.recipeById(chapter.recipeId)!;
            expect(chapter.recipeName, recipe.name);
            expect(chapter.note, recipe.culturalOrigin);
            expect(story.recipeIds, contains(recipe.id));
          }
          expect(story.lead, contains('Illustrative sample notes'));
        }
        expect(state.heritageStoryForRegion('Karnataka')?.region, 'Karnataka');
        expect(state.heritageStoryForRegion('Atlantis'), isNull);
      });
    });

    test('state persistence survives a fresh instance with same repository',
        () async {
      final planner = _MemoryPlannerRepository();
      final first = await _stateWith(planner);
      await first.planMeal(_entry(day, MealSlot.breakfast, 'masala_dosa'));
      await first.regenerateShoppingList();
      await first.addManualShoppingItem('Mangoes');
      final expectedItems = List<ShoppingItem>.of(first.shoppingItems);

      final second = await _stateWith(planner);
      expect(second.mealPlan, hasLength(1));
      expect(second.mealEntryFor(day, MealSlot.breakfast)?.recipeId,
          'masala_dosa');
      expect(second.shoppingItems, expectedItems);
    });
  });

  group('createDefaultPlannerRepository', () {
    test('uses the mobile default platform consistently', () {
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      expect(createDefaultPlannerRepository(), isA<PreferencesPlannerRepository>());
    });
  });
}
