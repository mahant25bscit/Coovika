import 'package:flutter/foundation.dart';

import '../core/utils/recipe_query.dart';

/// Holds the search, filter and sort state of the Explore tab.
///
/// It lives above the tab screens so Home and Categories can request a
/// filtered view and jump straight to Explore.
class ExploreController extends ChangeNotifier {
  String _query = '';
  String? _categoryId;
  String? _region;
  DietaryFilter _dietary = DietaryFilter.all;
  RecipeSortOption _sort = RecipeSortOption.featured;

  String get query => _query;
  String? get categoryId => _categoryId;
  String? get region => _region;
  DietaryFilter get dietary => _dietary;
  RecipeSortOption get sort => _sort;

  bool get hasActiveFilters =>
      _query.trim().isNotEmpty ||
      _categoryId != null ||
      _region != null ||
      _dietary != DietaryFilter.all;

  int get activeFilterCount {
    var count = 0;
    if (_query.trim().isNotEmpty) count++;
    if (_categoryId != null) count++;
    if (_region != null) count++;
    if (_dietary != DietaryFilter.all) count++;
    return count;
  }

  void setQuery(String value) {
    if (_query == value) return;
    _query = value;
    notifyListeners();
  }

  void setCategory(String? categoryId) {
    if (_categoryId == categoryId) return;
    _categoryId = categoryId;
    notifyListeners();
  }

  void toggleCategory(String categoryId) {
    setCategory(_categoryId == categoryId ? null : categoryId);
  }

  void setRegion(String? region) {
    if (_region == region) return;
    _region = region;
    notifyListeners();
  }

  void setDietary(DietaryFilter dietary) {
    if (_dietary == dietary) return;
    _dietary = dietary;
    notifyListeners();
  }

  void setSort(RecipeSortOption sort) {
    if (_sort == sort) return;
    _sort = sort;
    notifyListeners();
  }

  /// Resets all filters but keeps the current sort order.
  void clearFilters() {
    if (!hasActiveFilters) return;
    _query = '';
    _categoryId = null;
    _region = null;
    _dietary = DietaryFilter.all;
    notifyListeners();
  }

  /// Opens Explore focused on one category (used by Home and Categories).
  void showCategory(String categoryId) {
    _query = '';
    _categoryId = categoryId;
    _region = null;
    _dietary = DietaryFilter.all;
    _sort = RecipeSortOption.featured;
    notifyListeners();
  }

  /// Opens Explore focused on one region (used by Home regional collections).
  void showRegion(String region) {
    _query = '';
    _categoryId = null;
    _region = region;
    _dietary = DietaryFilter.all;
    _sort = RecipeSortOption.featured;
    notifyListeners();
  }

  /// Opens Explore with a search query (used by the Home search bar).
  void showSearch(String query) {
    _query = query;
    _categoryId = null;
    _region = null;
    _dietary = DietaryFilter.all;
    _sort = RecipeSortOption.featured;
    notifyListeners();
  }
}
