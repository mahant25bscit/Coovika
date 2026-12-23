import 'package:cookiva/core/utils/recipe_query.dart';
import 'package:cookiva/services/explore_controller.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late ExploreController controller;
  late int notifications;

  setUp(() {
    controller = ExploreController();
    notifications = 0;
    controller.addListener(() => notifications++);
  });

  tearDown(() {
    controller.dispose();
  });

  test('starts with neutral defaults and no active filters', () {
    expect(controller.query, isEmpty);
    expect(controller.categoryId, isNull);
    expect(controller.region, isNull);
    expect(controller.dietary, DietaryFilter.all);
    expect(controller.sort, RecipeSortOption.featured);
    expect(controller.hasActiveFilters, isFalse);
    expect(controller.activeFilterCount, 0);
  });

  test('setQuery updates, trims for filter counts and notifies once', () {
    controller.setQuery('dosa');
    expect(controller.query, 'dosa');
    expect(controller.hasActiveFilters, isTrue);
    expect(controller.activeFilterCount, 1);
    expect(notifications, 1);

    controller.setQuery('dosa');
    expect(notifications, 1);

    controller.setQuery('   ');
    expect(controller.hasActiveFilters, isFalse);
    expect(controller.activeFilterCount, 0);
  });

  test('setCategory and toggleCategory manage the category filter', () {
    controller.setCategory('sweets');
    expect(controller.categoryId, 'sweets');

    controller.toggleCategory('sweets');
    expect(controller.categoryId, isNull);

    controller.toggleCategory('breakfast');
    expect(controller.categoryId, 'breakfast');
    expect(controller.activeFilterCount, 1);
  });

  test('setRegion and setDietary update their filters', () {
    controller.setRegion('Kerala');
    controller.setDietary(DietaryFilter.nonVegetarian);

    expect(controller.region, 'Kerala');
    expect(controller.dietary, DietaryFilter.nonVegetarian);
    expect(controller.activeFilterCount, 2);
    expect(controller.hasActiveFilters, isTrue);
  });

  test('setSort changes ordering without counting as an active filter', () {
    controller.setSort(RecipeSortOption.nameAZ);

    expect(controller.sort, RecipeSortOption.nameAZ);
    expect(controller.hasActiveFilters, isFalse);
    expect(controller.activeFilterCount, 0);
  });

  test('activeFilterCount counts every active filter', () {
    controller.setQuery('paneer');
    controller.setCategory('dinner');
    controller.setRegion('Punjab');
    controller.setDietary(DietaryFilter.vegetarian);

    expect(controller.activeFilterCount, 4);
  });

  test('clearFilters resets filters but keeps the sort order', () {
    controller.setQuery('paneer');
    controller.setCategory('dinner');
    controller.setRegion('Punjab');
    controller.setDietary(DietaryFilter.vegetarian);
    controller.setSort(RecipeSortOption.quickest);

    controller.clearFilters();

    expect(controller.query, isEmpty);
    expect(controller.categoryId, isNull);
    expect(controller.region, isNull);
    expect(controller.dietary, DietaryFilter.all);
    expect(controller.sort, RecipeSortOption.quickest);
    expect(controller.hasActiveFilters, isFalse);
  });

  test('clearFilters does nothing when no filter is active', () {
    final before = notifications;
    controller.clearFilters();
    expect(notifications, before);
  });

  test('showCategory jumps to a category with default sorting', () {
    controller.setQuery('dosa');
    controller.setRegion('Kerala');
    controller.setDietary(DietaryFilter.vegetarian);
    controller.setSort(RecipeSortOption.newest);

    controller.showCategory('sweets');

    expect(controller.query, isEmpty);
    expect(controller.categoryId, 'sweets');
    expect(controller.region, isNull);
    expect(controller.dietary, DietaryFilter.all);
    expect(controller.sort, RecipeSortOption.featured);
    expect(controller.activeFilterCount, 1);
  });

  test('showRegion jumps to a region only', () {
    controller.setCategory('sweets');
    controller.setQuery('jamun');

    controller.showRegion('West Bengal');

    expect(controller.query, isEmpty);
    expect(controller.categoryId, isNull);
    expect(controller.region, 'West Bengal');
    expect(controller.dietary, DietaryFilter.all);
    expect(controller.sort, RecipeSortOption.featured);
    expect(controller.activeFilterCount, 1);
  });

  test('showSearch jumps to a search query only', () {
    controller.setCategory('sweets');
    controller.setRegion('West Bengal');
    controller.setSort(RecipeSortOption.nameZA);

    controller.showSearch('rasgulla');

    expect(controller.query, 'rasgulla');
    expect(controller.categoryId, isNull);
    expect(controller.region, isNull);
    expect(controller.dietary, DietaryFilter.all);
    expect(controller.sort, RecipeSortOption.featured);
    expect(controller.activeFilterCount, 1);
  });
}
