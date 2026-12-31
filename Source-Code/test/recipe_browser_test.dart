import 'dart:async';

import 'package:coovika/core/constants/app_strings.dart';
import 'package:coovika/data/data_sources/local/recipe_local_data_source.dart';
import 'package:coovika/data/data_sources/local/shared_preferences_recipe_data_source.dart';
import 'package:coovika/data/recipe_seed_data.dart';
import 'package:coovika/features/explore/screens/explore_screen.dart';
import 'package:coovika/features/shell/app_shell.dart';
import 'package:coovika/model/recipe.dart';
import 'package:coovika/repositories/recipe_repository.dart';
import 'package:coovika/shared/widgets/coovika_components.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('Explore loads cached sample recipes without a network source', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});

    await tester.pumpWidget(const MaterialApp(home: ExploreScreen()));
    expect(find.byType(CoovikaLoadingIndicator), findsOneWidget);

    await tester.pumpAndSettle();
    expect(find.text('Chettinad Pepper Chicken'), findsOneWidget);
    expect(find.text('Kumbakonam Degree Coffee'), findsOneWidget);
  });

  testWidgets('Explore collections filter recipes and clear all filters', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await tester.pumpWidget(const MaterialApp(home: ExploreScreen()));
    await tester.pumpAndSettle();

    await tester.ensureVisible(
      find.widgetWithText(ChoiceChip, AppStrings.exploreCollectionFeatured),
    );
    await tester.tap(
      find.widgetWithText(ChoiceChip, AppStrings.exploreCollectionFeatured),
    );
    await tester.pumpAndSettle();
    expect(find.text('2 recipes'), findsNWidgets(2));
    expect(find.text('Chettinad Pepper Chicken'), findsOneWidget);

    await tester.ensureVisible(find.text(AppStrings.exploreClearFilters));
    await tester.tap(find.text(AppStrings.exploreClearFilters));
    await tester.pumpAndSettle();
    expect(find.text('8 recipes'), findsNWidgets(2));
  });

  testWidgets('Explore searches ingredients and keeps recent searches', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await tester.pumpWidget(const MaterialApp(home: ExploreScreen()));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(SearchBar), 'nannari');
    await tester.pumpAndSettle();
    expect(find.text('Madurai Jigarthanda'), findsOneWidget);
    expect(find.text('Chettinad Pepper Chicken'), findsNothing);

    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(AppStrings.exploreSearchClear));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.exploreRecentSearches), findsOneWidget);
    expect(find.widgetWithText(ActionChip, 'nannari'), findsOneWidget);

    await tester.tap(find.text(AppStrings.exploreClearRecentSearches));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.exploreRecentSearches), findsNothing);
  });

  testWidgets('Explore displays an empty state for an empty local store', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      SharedPreferencesRecipeDataSource.storageKey: '[]',
    });

    await tester.pumpWidget(const MaterialApp(home: ExploreScreen()));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.exploreEmptyTitle), findsOneWidget);
  });

  testWidgets('Explore reports a data error and retries the repository', (
    WidgetTester tester,
  ) async {
    final _RetryingDataSource dataSource = _RetryingDataSource();

    await tester.pumpWidget(
      MaterialApp(
        home: ExploreScreen(
          repository: RecipeRepository(localDataSource: dataSource),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.componentErrorTitle), findsOneWidget);

    await tester.tap(find.text(AppStrings.componentRetry));
    await tester.pumpAndSettle();

    expect(find.text('Chettinad Pepper Chicken'), findsOneWidget);
  });

  testWidgets('Explore shows loading while local storage is pending', (
    WidgetTester tester,
  ) async {
    final Completer<List<Recipe>?> completer = Completer<List<Recipe>?>();

    await tester.pumpWidget(
      MaterialApp(
        home: ExploreScreen(
          repository: RecipeRepository(
            localDataSource: _PendingDataSource(completer),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.text(AppStrings.exploreLoading), findsOneWidget);

    completer.complete(RecipeSeedData.recipes);
    await tester.pumpAndSettle();
    expect(find.text('Chettinad Pepper Chicken'), findsOneWidget);
  });

  testWidgets('Favorite state persists and appears in the Saved tab', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});

    await tester.pumpWidget(const MaterialApp(home: AppShell()));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip(AppStrings.recipeCardSave).first);
    await tester.pumpAndSettle();
    expect(find.byTooltip(AppStrings.recipeCardUnsave), findsWidgets);

    await tester.tap(find.text(AppStrings.navSaved));
    await tester.pumpAndSettle();
    expect(find.text('Chettinad Pepper Chicken'), findsOneWidget);
  });
}

class _RetryingDataSource implements RecipeLocalDataSource {
  bool _firstRead = true;

  @override
  Future<List<Recipe>?> readRecipes() async {
    if (_firstRead) {
      _firstRead = false;
      throw const FormatException('Temporary local data read failure.');
    }
    return RecipeSeedData.recipes;
  }

  @override
  Future<void> writeRecipes(List<Recipe> recipes) async {}

  @override
  Future<Set<String>> readFavoriteRecipeIds() async => <String>{};

  @override
  Future<void> writeFavoriteRecipeIds(Set<String> recipeIds) async {}

  @override
  Future<List<String>> readRecentSearches() async => <String>[];

  @override
  Future<void> writeRecentSearches(List<String> searches) async {}
}

class _PendingDataSource implements RecipeLocalDataSource {
  const _PendingDataSource(this.completer);

  final Completer<List<Recipe>?> completer;

  @override
  Future<List<Recipe>?> readRecipes() => completer.future;

  @override
  Future<void> writeRecipes(List<Recipe> recipes) async {}

  @override
  Future<Set<String>> readFavoriteRecipeIds() async => <String>{};

  @override
  Future<void> writeFavoriteRecipeIds(Set<String> recipeIds) async {}

  @override
  Future<List<String>> readRecentSearches() async => <String>[];

  @override
  Future<void> writeRecentSearches(List<String> searches) async {}
}
