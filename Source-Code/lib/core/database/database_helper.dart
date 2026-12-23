import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../../data/sources/sample_categories.dart';
import '../../data/sources/sample_recipes.dart';

/// Owns the Cookiva SQLite database lifecycle: schema creation, idempotent
/// seeding from the bundled sample catalogue and safe future migrations.
class DatabaseHelper {
  DatabaseHelper({
    this.factory,
    String? path,
    this.fileName = 'cookiva.db',
  }) : _customPath = path;

  /// Shared helper used by the Android/iOS application.
  static final DatabaseHelper instance = DatabaseHelper();

  static const int databaseVersion = 2;
  static const String recipesTable = 'recipes';
  static const String categoriesTable = 'categories';
  static const String mealPlanTable = 'meal_plan_entries';
  static const String shoppingListTable = 'shopping_list_items';

  final DatabaseFactory? factory;
  final String? _customPath;
  final String fileName;

  Database? _database;

  Future<Database> get database async {
    final existing = _database;
    if (existing != null && existing.isOpen) return existing;
    final opened = await _open();
    _database = opened;
    return opened;
  }

  Future<Database> _open() async {
    final databaseFactoryToUse = factory ?? databaseFactory;
    final String dbPath;
    if (_customPath != null) {
      dbPath = _customPath;
    } else {
      final directory = await databaseFactoryToUse.getDatabasesPath();
      dbPath = p.join(directory, fileName);
    }
    return databaseFactoryToUse.openDatabase(
      dbPath,
      options: OpenDatabaseOptions(
        version: databaseVersion,
        onCreate: _onCreate,
        onOpen: _seedIfEmpty,
        onUpgrade: _onUpgrade,
      ),
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE $categoriesTable (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        description TEXT NOT NULL,
        image TEXT NOT NULL,
        icon_key TEXT NOT NULL,
        sort_order INTEGER NOT NULL DEFAULT 0
      )
    ''');
    await db.execute('''
      CREATE TABLE $recipesTable (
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
        step_timers TEXT NOT NULL DEFAULT '{}',
        is_favourite INTEGER NOT NULL DEFAULT 0,
        sort_order INTEGER NOT NULL DEFAULT 0
      )
    ''');
    await db.execute(
      'CREATE INDEX idx_recipes_category ON $recipesTable (category)',
    );
    await db.execute(
      'CREATE INDEX idx_recipes_region ON $recipesTable (region)',
    );
    await _createPlannerTables(db);
    await _seedCatalog(db);
  }

  /// Version 2 tables for the offline weekly meal planner and shopping list.
  /// Uses `IF NOT EXISTS` so the same code is safe on fresh installs and
  /// upgrades, and never touches existing recipe/favourite rows.
  Future<void> _createPlannerTables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $mealPlanTable (
        plan_date TEXT NOT NULL,
        slot TEXT NOT NULL,
        recipe_id TEXT NOT NULL,
        PRIMARY KEY (plan_date, slot)
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $shoppingListTable (
        id TEXT PRIMARY KEY,
        text TEXT NOT NULL,
        category TEXT NOT NULL,
        source TEXT NOT NULL,
        auto_key TEXT,
        is_checked INTEGER NOT NULL DEFAULT 0,
        created_at INTEGER NOT NULL DEFAULT 0
      )
    ''');
  }

  /// Seeds missing rows so upgrades or interrupted first launches self-heal.
  Future<void> _seedIfEmpty(Database db) async {
    await _seedCatalog(db);
  }

  Future<void> _seedCatalog(Database db) async {
    final categoryCount = Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM $categoriesTable'),
        ) ??
        0;
    if (categoryCount == 0) {
      final batch = db.batch();
      for (final category in SampleCategories.all) {
        batch.insert(
          categoriesTable,
          category.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      await batch.commit(noResult: true);
    }

    final recipeCount = Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM $recipesTable'),
        ) ??
        0;
    if (recipeCount == 0) {
      final batch = db.batch();
      for (var i = 0; i < sampleRecipes.length; i++) {
        final recipe = sampleRecipes[i];
        batch.insert(
          recipesTable,
          <String, Object?>{
            ...recipe.toMap(),
            'is_favourite': 0,
            'sort_order': i,
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      await batch.commit(noResult: true);
    }
  }

  /// Migration hook. Version 1 is the initial schema; version 2 adds the meal
  /// planner and shopping-list tables (plus the `step_timers` recipe column on
  /// upgraded installs). Existing favourites and recipe rows are preserved.
  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await _createPlannerTables(db);
      await _ensureStepTimersColumn(db);
    }
    await _seedCatalog(db);
  }

  /// Adds the `step_timers` column to a version-1 recipes table without
  /// touching existing rows, then backfills timers from the bundled catalogue.
  Future<void> _ensureStepTimersColumn(Database db) async {
    final columns = await db.rawQuery('PRAGMA table_info($recipesTable)');
    final hasColumn = columns.any((row) => row['name'] == 'step_timers');
    if (!hasColumn) {
      await db.execute(
        "ALTER TABLE $recipesTable ADD COLUMN step_timers TEXT NOT NULL DEFAULT '{}'",
      );
    }
    for (final recipe in sampleRecipes) {
      if (recipe.stepTimers.isEmpty) continue;
      await db.update(
        recipesTable,
        <String, Object?>{
          'step_timers': recipe.toMap()['step_timers'],
        },
        where: "id = ? AND (step_timers IS NULL OR step_timers = '{}')",
        whereArgs: <Object?>[recipe.id],
      );
    }
  }

  Future<void> close() async {
    final db = _database;
    if (db != null && db.isOpen) {
      await db.close();
    }
    _database = null;
  }
}
