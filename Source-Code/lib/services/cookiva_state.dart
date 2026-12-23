import 'package:material_ui/material_ui.dart';

import '../core/utils/recipe_query.dart';
import '../core/utils/shopping_list_generator.dart';
import '../data/repositories/planner_repository.dart';
import '../data/repositories/recipe_repository.dart';
import '../data/repositories/settings_repository.dart';
import '../data/sources/sample_heritage_stories.dart';
import '../models/heritage_story.dart';
import '../models/meal_plan.dart';
import '../models/recipe.dart';
import '../models/recipe_category.dart';
import '../models/shopping_item.dart';

/// Application-wide reactive state for Cookiva.
///
/// Uses Flutter's built-in [ChangeNotifier] so no third-party state library is
/// needed. It owns the recipe catalogue, categories, favourites, theme
/// preference, offline meal plan, shopping list and heritage stories, and
/// exposes them to the widget tree through `CookivaScope`.
class CookivaState extends ChangeNotifier {
  CookivaState({
    required this.recipeRepository,
    this.settingsRepository = const SettingsRepository(),
    PlannerRepository? plannerRepository,
  }) : plannerRepository =
            plannerRepository ?? createDefaultPlannerRepository();

  final RecipeRepository recipeRepository;
  final SettingsRepository settingsRepository;
  final PlannerRepository plannerRepository;

  bool _isLoading = false;
  bool _isInitialized = false;
  String? _errorMessage;
  List<Recipe> _recipes = const <Recipe>[];
  List<RecipeCategory> _categories = const <RecipeCategory>[];
  Set<String> _favouriteIds = <String>{};
  ThemeMode _themeMode = ThemeMode.system;
  List<MealPlanEntry> _mealPlan = <MealPlanEntry>[];
  List<ShoppingItem> _shoppingItems = <ShoppingItem>[];
  bool _shoppingAutoGenerateChecked = false;
  int _manualItemSequence = 0;

  bool get isLoading => _isLoading;
  bool get isInitialized => _isInitialized;
  String? get errorMessage => _errorMessage;
  List<Recipe> get recipes => List<Recipe>.unmodifiable(_recipes);
  List<RecipeCategory> get categories =>
      List<RecipeCategory>.unmodifiable(_categories);
  Set<String> get favouriteIds => Set<String>.unmodifiable(_favouriteIds);
  ThemeMode get themeMode => _themeMode;
  List<MealPlanEntry> get mealPlan =>
      List<MealPlanEntry>.unmodifiable(_mealPlan);
  List<ShoppingItem> get shoppingItems =>
      List<ShoppingItem>.unmodifiable(_shoppingItems);

  bool get hasError => _errorMessage != null;
  int get plannedMealCount => _mealPlan.length;
  int get checkedShoppingCount =>
      _shoppingItems.where((item) => item.isChecked).length;
  int get pendingShoppingCount =>
      _shoppingItems.where((item) => !item.isChecked).length;

  /// Loads theme preference and the offline recipe library. Safe to call
  /// again from an error state to retry.
  Future<void> initialize() async {
    if (_isLoading) return;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final themeMode = await settingsRepository.loadThemeMode();
      await recipeRepository.initialize();
      final recipes = await recipeRepository.getRecipes();
      final categories = await recipeRepository.getCategories();
      final favourites = await recipeRepository.getFavouriteIds();

      _recipes = List<Recipe>.of(recipes);
      _categories = List<RecipeCategory>.of(categories)
        ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
      _favouriteIds = favourites
          .where((id) => _recipes.any((recipe) => recipe.id == id))
          .toSet();
      _themeMode = themeMode;
      _isInitialized = true;
      await _loadPlannerData();
    } catch (error) {
      _errorMessage =
          'Cookiva could not open the offline recipe library. Please try again.';
      debugPrint('CookivaState.initialize failed: $error');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Planner storage is loaded separately so a planner problem can never stop
  /// the recipe library from opening.
  Future<void> _loadPlannerData() async {
    try {
      final entries = await plannerRepository.loadMealPlan();
      final valid = entries
          .where((entry) => recipeById(entry.recipeId) != null)
          .toList()
        ..sort(_compareEntries);
      final items = await plannerRepository.loadShoppingItems();
      _mealPlan = valid;
      _shoppingItems = List<ShoppingItem>.of(items);
    } catch (error) {
      _mealPlan = <MealPlanEntry>[];
      _shoppingItems = <ShoppingItem>[];
      debugPrint('CookivaState planner load failed: $error');
    }
  }

  static int _compareEntries(MealPlanEntry a, MealPlanEntry b) {
    final byDate = a.date.compareTo(b.date);
    if (byDate != 0) return byDate;
    return a.slot.index.compareTo(b.slot.index);
  }

  Recipe? recipeById(String id) {
    for (final recipe in _recipes) {
      if (recipe.id == id) return recipe;
    }
    return null;
  }

  bool isFavourite(String recipeId) => _favouriteIds.contains(recipeId);

  /// Toggles a recipe's favourite state and persists it. The UI updates
  /// immediately and rolls back if persistence fails.
  Future<void> toggleFavourite(String recipeId) async {
    if (recipeById(recipeId) == null) return;
    final wasFavourite = _favouriteIds.contains(recipeId);
    final next = !wasFavourite;
    if (next) {
      _favouriteIds.add(recipeId);
    } else {
      _favouriteIds.remove(recipeId);
    }
    notifyListeners();
    try {
      await recipeRepository.setFavourite(recipeId, next);
    } catch (error) {
      if (next) {
        _favouriteIds.remove(recipeId);
      } else {
        _favouriteIds.add(recipeId);
      }
      notifyListeners();
      debugPrint('CookivaState.toggleFavourite failed: $error');
    }
  }

  Future<void> clearFavourites() async {
    if (_favouriteIds.isEmpty) return;
    final previous = Set<String>.of(_favouriteIds);
    _favouriteIds.clear();
    notifyListeners();
    try {
      await recipeRepository.clearFavourites();
    } catch (error) {
      _favouriteIds = previous;
      notifyListeners();
      debugPrint('CookivaState.clearFavourites failed: $error');
    }
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    if (_themeMode == mode) return;
    _themeMode = mode;
    notifyListeners();
    try {
      await settingsRepository.saveThemeMode(mode);
    } catch (error) {
      debugPrint('CookivaState.setThemeMode failed: $error');
    }
  }

  // ---------------------------------------------------------------------------
  // Weekly meal planner
  // ---------------------------------------------------------------------------

  /// The entry planned for [date] and [slot], or `null` when the slot is free.
  MealPlanEntry? mealEntryFor(DateTime date, MealSlot slot) {
    final key = MealPlanDate.key(date);
    for (final entry in _mealPlan) {
      if (entry.dateKey == key && entry.slot == slot) return entry;
    }
    return null;
  }

  /// All entries planned for the calendar day [date], in slot order.
  List<MealPlanEntry> entriesForDate(DateTime date) {
    final key = MealPlanDate.key(date);
    final entries = _mealPlan
        .where((entry) => entry.dateKey == key)
        .toList()
      ..sort((a, b) => a.slot.index.compareTo(b.slot.index));
    return List<MealPlanEntry>.unmodifiable(entries);
  }

  /// Number of meals planned in the Monday-start week containing [date].
  int mealsPlannedForWeek(DateTime date) {
    final start = MealPlanDate.weekStart(date);
    final end = MealPlanDate.addDays(start, 7);
    return _mealPlan
        .where(
          (entry) =>
              !entry.date.isBefore(start) && entry.date.isBefore(end),
        )
        .length;
  }

  /// Plans [entry] in its (date, slot). A slot holds one recipe, so an
  /// occupied slot is replaced. Persists optimistically with rollback.
  Future<void> planMeal(MealPlanEntry entry) async {
    if (recipeById(entry.recipeId) == null) return;
    final existing = mealEntryFor(entry.date, entry.slot);
    if (existing != null && existing.recipeId == entry.recipeId) return;
    final previous = List<MealPlanEntry>.of(_mealPlan);
    final next = _mealPlan
        .where((item) => item.id != entry.id)
        .toList()
      ..add(entry)
      ..sort(_compareEntries);
    _mealPlan = next;
    notifyListeners();
    try {
      await plannerRepository.saveMealPlan(_mealPlan);
    } catch (error) {
      _mealPlan = previous;
      notifyListeners();
      debugPrint('CookivaState.planMeal failed: $error');
    }
  }

  /// Removes the meal planned for [date] and [slot] if there is one.
  Future<void> removeMeal(DateTime date, MealSlot slot) async {
    final id = '${MealPlanDate.key(date)}|${slot.id}';
    if (!_mealPlan.any((entry) => entry.id == id)) return;
    final previous = List<MealPlanEntry>.of(_mealPlan);
    _mealPlan = _mealPlan.where((entry) => entry.id != id).toList();
    notifyListeners();
    try {
      await plannerRepository.saveMealPlan(_mealPlan);
    } catch (error) {
      _mealPlan = previous;
      notifyListeners();
      debugPrint('CookivaState.removeMeal failed: $error');
    }
  }

  // ---------------------------------------------------------------------------
  // Shopping list
  // ---------------------------------------------------------------------------

  /// Generates the shopping list once on first open when the list is empty
  /// and the meal plan is not. Never runs again in the same app session, so
  /// a list the user intentionally empties stays empty.
  Future<void> ensureShoppingListAutoGenerated() async {
    if (_shoppingAutoGenerateChecked) return;
    _shoppingAutoGenerateChecked = true;
    if (_shoppingItems.isEmpty && _mealPlan.isNotEmpty) {
      await regenerateShoppingList();
    }
  }

  /// Rebuilds auto items from the current meal plan and merges them into the
  /// existing list: manual items are kept, matching auto items keep their
  /// checked state, and removed meals drop their auto items.
  Future<void> regenerateShoppingList() async {
    final generated = ShoppingListGenerator.generate(
      entries: _mealPlan,
      recipeById: recipeById,
    );
    final merged = ShoppingListGenerator.merge(
      existing: _shoppingItems,
      generated: generated,
    );
    final previous = List<ShoppingItem>.of(_shoppingItems);
    _shoppingItems = merged;
    notifyListeners();
    try {
      await plannerRepository.saveShoppingItems(_shoppingItems);
    } catch (error) {
      _shoppingItems = previous;
      notifyListeners();
      debugPrint('CookivaState.regenerateShoppingList failed: $error');
    }
  }

  /// Adds a user-written item to the shopping list.
  Future<void> addManualShoppingItem(String text) async {
    final cleaned = text.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (cleaned.isEmpty) return;
    final previous = List<ShoppingItem>.of(_shoppingItems);
    var maxCreatedAt = -1;
    for (final item in _shoppingItems) {
      if (item.createdAt > maxCreatedAt) maxCreatedAt = item.createdAt;
    }
    final item = ShoppingItem(
      id: 'manual:${_manualItemSequence++}:'
          '${DateTime.now().microsecondsSinceEpoch}',
      text: cleaned,
      category: ShoppingListGenerator.categorize(cleaned),
      source: ShoppingItemSource.manual,
      createdAt: maxCreatedAt + 1,
    );
    _shoppingItems = <ShoppingItem>[..._shoppingItems, item];
    notifyListeners();
    try {
      await plannerRepository.saveShoppingItems(_shoppingItems);
    } catch (error) {
      _shoppingItems = previous;
      notifyListeners();
      debugPrint('CookivaState.addManualShoppingItem failed: $error');
    }
  }

  /// Toggles the checked state of the shopping item with [id].
  Future<void> toggleShoppingItem(String id) async {
    final index = _shoppingItems.indexWhere((item) => item.id == id);
    if (index < 0) return;
    final previous = List<ShoppingItem>.of(_shoppingItems);
    final item = _shoppingItems[index];
    final next = List<ShoppingItem>.of(_shoppingItems)
      ..[index] = item.copyWith(isChecked: !item.isChecked);
    _shoppingItems = next;
    notifyListeners();
    try {
      await plannerRepository.saveShoppingItems(_shoppingItems);
    } catch (error) {
      _shoppingItems = previous;
      notifyListeners();
      debugPrint('CookivaState.toggleShoppingItem failed: $error');
    }
  }

  /// Removes a single shopping item (manual or auto).
  Future<void> removeShoppingItem(String id) async {
    if (!_shoppingItems.any((item) => item.id == id)) return;
    final previous = List<ShoppingItem>.of(_shoppingItems);
    _shoppingItems = _shoppingItems.where((item) => item.id != id).toList();
    notifyListeners();
    try {
      await plannerRepository.saveShoppingItems(_shoppingItems);
    } catch (error) {
      _shoppingItems = previous;
      notifyListeners();
      debugPrint('CookivaState.removeShoppingItem failed: $error');
    }
  }

  /// Removes every checked item from the shopping list.
  Future<void> clearCheckedShoppingItems() async {
    if (!_shoppingItems.any((item) => item.isChecked)) return;
    final previous = List<ShoppingItem>.of(_shoppingItems);
    _shoppingItems =
        _shoppingItems.where((item) => !item.isChecked).toList(growable: true);
    notifyListeners();
    try {
      await plannerRepository.saveShoppingItems(_shoppingItems);
    } catch (error) {
      _shoppingItems = previous;
      notifyListeners();
      debugPrint('CookivaState.clearCheckedShoppingItems failed: $error');
    }
  }

  // ---------------------------------------------------------------------------
  // Heritage stories
  // ---------------------------------------------------------------------------

  /// Illustrative regional heritage stories derived from the bundled recipes'
  /// `culturalOrigin` notes.
  List<HeritageStory> get heritageStories =>
      List<HeritageStory>.unmodifiable(
        buildSampleHeritageStories(_recipes),
      );

  HeritageStory? heritageStoryForRegion(String region) =>
      findHeritageStory(heritageStories, region);

  // ---------------------------------------------------------------------------
  // Derived recipe collections
  // ---------------------------------------------------------------------------

  List<Recipe> get featuredRecipes =>
      _recipes.where((recipe) => recipe.isFeatured).toList(growable: false);

  List<Recipe> get popularRecipes =>
      _recipes.where((recipe) => recipe.isPopular).toList(growable: false);

  List<Recipe> get recentlyAddedRecipes {
    final sorted = List<Recipe>.of(_recipes)
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return sorted.take(6).toList(growable: false);
  }

  /// Favourites ordered with the most recently published recipe first.
  List<Recipe> get favouriteRecipes {
    final saved = _recipes
        .where((recipe) => _favouriteIds.contains(recipe.id))
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return List<Recipe>.unmodifiable(saved);
  }

  /// Recipes matching a category. Dietary categories (Vegetarian /
  /// Non-Vegetarian) match the recipe's vegetarian flag.
  List<Recipe> recipesForCategory(String categoryId) {
    return _recipes
        .where((recipe) => RecipeQuery.matchesCategory(recipe, categoryId))
        .toList(growable: false);
  }

  int recipeCountForCategory(String categoryId) =>
      recipesForCategory(categoryId).length;

  List<String> get regions => RecipeQuery.regions(_recipes);

  List<Recipe> recipesForRegion(String region) {
    return _recipes
        .where((recipe) => RecipeQuery.matchesRegion(recipe, region))
        .toList(growable: false);
  }

  int get vegetarianCount =>
      _recipes.where((recipe) => recipe.isVegetarian).length;

  int get nonVegetarianCount =>
      _recipes.where((recipe) => !recipe.isVegetarian).length;
}
