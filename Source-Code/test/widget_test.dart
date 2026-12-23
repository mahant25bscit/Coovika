import 'package:cookiva/app.dart';
import 'package:cookiva/core/utils/recipe_query.dart';
import 'package:cookiva/data/repositories/recipe_repository.dart';
import 'package:cookiva/data/repositories/settings_repository.dart';
import 'package:cookiva/data/sources/sample_categories.dart';
import 'package:cookiva/features/recipes/recipe_details_screen.dart';
import 'package:cookiva/models/recipe.dart';
import 'package:cookiva/models/recipe_category.dart';
import 'package:cookiva/services/cookiva_state.dart';
import 'package:cookiva/widgets/category_chip.dart';
import 'package:cookiva/widgets/recipe_card.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<CookivaState> _newState({
  Map<String, Object> preferences = const <String, Object>{},
}) async {
  SharedPreferences.setMockInitialValues(preferences);
  final prefs = await SharedPreferences.getInstance();
  final state = CookivaState(
    recipeRepository: PreferencesRecipeRepository(preferences: prefs),
  );
  await state.initialize();
  return state;
}

Future<CookivaState> _pumpApp(
  WidgetTester tester, {
  CookivaState? state,
  Map<String, Object> preferences = const <String, Object>{},
}) async {
  final appState = state ?? await _newState(preferences: preferences);
  await tester.pumpWidget(
    CookivaApp(
      state: appState,
      splashDuration: const Duration(milliseconds: 200),
    ),
  );
  await tester.pump(const Duration(milliseconds: 250));
  await tester.pumpAndSettle();
  return appState;
}

Future<void> _tapNav(WidgetTester tester, String destination) async {
  await tester.tap(find.byKey(ValueKey<String>('nav_$destination')));
  await tester.pumpAndSettle();
}

/// The outer vertical [Scrollable] belonging to a keyed [CustomScrollView].
///
/// Nested grids inside the view are skipped by taking the first match.
Finder _verticalScrollable(String pageStorageKey) {
  return find
      .descendant(
        of: find.byKey(PageStorageKey<String>(pageStorageKey)),
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is Scrollable &&
              widget.axisDirection == AxisDirection.down &&
              widget.physics is! NeverScrollableScrollPhysics,
        ),
      )
      .first;
}

Future<void> _pumpSearch(WidgetTester tester, String query) async {
  await tester.enterText(
    find.byKey(const Key('explore_search_field')),
    query,
  );
  await tester.pumpAndSettle();
}

String _countLabel(int shown, int total) =>
    '$shown of $total ${total == 1 ? 'recipe' : 'recipes'}';

void main() {
  group('Splash and navigation', () {
    testWidgets('shows Cookiva branding then transitions into the home tab',
        (tester) async {
      final state = await _newState();
      await tester.pumpWidget(
        CookivaApp(
          state: state,
          splashDuration: const Duration(milliseconds: 200),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('Cookiva'), findsOneWidget);
      expect(find.text('Recipes. Roots. Stories.'), findsOneWidget);
      expect(
        find.text('A curated journey through India\'s culinary heritage'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('home_greeting')), findsNothing);

      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpAndSettle();

      expect(find.text('Cookiva'), findsNothing);
      expect(find.byKey(const Key('home_greeting')), findsOneWidget);
      expect(find.text('What shall we cook today?'), findsOneWidget);
    });

    testWidgets('bottom navigation switches between all five tabs',
        (tester) async {
      await _pumpApp(tester);

      expect(find.byKey(const Key('home_greeting')), findsOneWidget);
      expect(find.byType(NavigationBar), findsOneWidget);

      await _tapNav(tester, 'explore');
      expect(find.byKey(const Key('explore_title')), findsOneWidget);
      expect(find.byKey(const Key('explore_search_field')), findsOneWidget);
      expect(find.byKey(const Key('home_greeting')), findsNothing);

      await _tapNav(tester, 'categories');
      expect(find.byKey(const Key('categories_title')), findsOneWidget);
      expect(find.byKey(const Key('explore_title')), findsNothing);

      await _tapNav(tester, 'favourites');
      expect(find.byKey(const Key('favourites_title')), findsOneWidget);
      expect(find.text('No favourites yet'), findsOneWidget);

      await _tapNav(tester, 'settings');
      expect(find.byKey(const Key('settings_title')), findsOneWidget);
      expect(find.text('Make Cookiva feel at home'), findsOneWidget);

      await _tapNav(tester, 'home');
      expect(find.byKey(const Key('home_greeting')), findsOneWidget);
    });

    testWidgets('all tabs render on a narrow phone viewport', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await _pumpApp(tester);
      expect(find.byKey(const Key('home_greeting')), findsOneWidget);

      for (final tab in <String>[
        'explore',
        'categories',
        'favourites',
        'settings',
        'home',
      ]) {
        await _tapNav(tester, tab);
        expect(tester.takeException(), isNull);
      }
      // Scroll through the home and settings pages to catch overflow errors.
      await tester.drag(
        _verticalScrollable('home_scroll'),
        const Offset(0, -1200),
      );
      await tester.pumpAndSettle();
      await _tapNav(tester, 'settings');
      await tester.drag(
        _verticalScrollable('settings_scroll'),
        const Offset(0, -1200),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('shows a retry state when the library fails to load',
        (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final prefs = await SharedPreferences.getInstance();
      final state = CookivaState(
        recipeRepository: _FlakyRepository(
          PreferencesRecipeRepository(preferences: prefs),
        ),
      );
      await state.initialize();
      expect(state.hasError, isTrue);

      await tester.pumpWidget(
        CookivaApp(
          state: state,
          splashDuration: const Duration(milliseconds: 200),
        ),
      );
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pumpAndSettle();

      expect(find.text('We could not open the library'), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);

      (state.recipeRepository as _FlakyRepository).shouldFail = false;
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();

      expect(find.text('We could not open the library'), findsNothing);
      expect(find.byKey(const Key('home_greeting')), findsOneWidget);
    });
  });

  group('Home screen', () {
    testWidgets('renders greeting, featured carousel and category shortcuts',
        (tester) async {
      final state = await _pumpApp(tester);

      expect(find.byKey(const Key('home_greeting')), findsOneWidget);
      expect(find.byKey(const Key('home_search_field')), findsOneWidget);
      expect(find.byKey(const Key('home_featured_list')), findsOneWidget);
      expect(find.text('Featured recipes'), findsOneWidget);

      final featured = state.featuredRecipes;
      expect(featured, isNotEmpty);
      expect(
        find.byKey(ValueKey<String>('home_featured_${featured.first.id}')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('home_favourites_prompt')), findsOneWidget);
    });

    testWidgets('submitting a search jumps to Explore with filtered results',
        (tester) async {
      final state = await _pumpApp(tester);

      await tester.enterText(
        find.byKey(const Key('home_search_field')),
        'paneer',
      );
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('explore_title')), findsOneWidget);
      final field = tester.widget<TextField>(
        find.byKey(const Key('explore_search_field')),
      );
      expect(field.controller?.text, 'paneer');

      final expected = RecipeQuery.filter(recipes: state.recipes, query: 'paneer');
      expect(expected, isNotEmpty);
      expect(
        find.text(_countLabel(expected.length, state.recipes.length)),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('explore_recipe_palak_paneer')),
        findsOneWidget,
      );
    });

    testWidgets('empty home search opens the unfiltered Explore tab',
        (tester) async {
      final state = await _pumpApp(tester);

      // The arrow button submits the (empty) search field.
      await tester.tap(find.byTooltip('Search recipes'));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('explore_title')), findsOneWidget);
      expect(
        find.text(_countLabel(state.recipes.length, state.recipes.length)),
        findsOneWidget,
      );
    });

    testWidgets('category shortcut on Home opens Explore filtered by category',
        (tester) async {
      final state = await _pumpApp(tester);
      final sweets = state.recipesForCategory(SampleCategories.sweets);
      expect(sweets, isNotEmpty);

      final tile = find.byKey(const ValueKey<String>('home_category_sweets'));
      await tester.ensureVisible(tile);
      await tester.pumpAndSettle();
      await tester.tap(tile);
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('explore_title')), findsOneWidget);
      expect(
        find.text(_countLabel(sweets.length, state.recipes.length)),
        findsOneWidget,
      );
      final chip = tester.widget<CategoryChip>(
        find.byKey(const ValueKey<String>('explore_category_sweets')),
      );
      expect(chip.selected, isTrue);
    });

    testWidgets('tapping a featured recipe opens its details screen',
        (tester) async {
      await _pumpApp(tester);

      final card = find.byKey(const ValueKey<String>('home_featured_masala_dosa'));
      expect(card, findsOneWidget);
      await tester.tap(card);
      await tester.pumpAndSettle();

      expect(find.byType(RecipeDetailsScreen), findsOneWidget);
      expect(find.text('Masala Dosa'), findsOneWidget);
      expect(find.text('Cultural roots'), findsOneWidget);
    });
  });

  group('Explore screen', () {
    testWidgets('live search narrows results, shows empty state and clears',
        (tester) async {
      final state = await _pumpApp(tester);
      await _tapNav(tester, 'explore');

      expect(
        find.text(_countLabel(state.recipes.length, state.recipes.length)),
        findsOneWidget,
      );

      await _pumpSearch(tester, 'paneer');
      final paneer = RecipeQuery.filter(recipes: state.recipes, query: 'paneer');
      expect(
        find.text(_countLabel(paneer.length, state.recipes.length)),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('explore_recipe_palak_paneer')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('explore_clear_filters')),
        findsOneWidget,
      );

      await _pumpSearch(tester, 'zzzz-no-such-dish');
      expect(find.text('No recipes found'), findsOneWidget);
      expect(find.byType(RecipeCard), findsNothing);

      final clearButton = find.text('Clear all filters');
      await tester.ensureVisible(clearButton);
      await tester.pumpAndSettle();
      await tester.tap(clearButton);
      await tester.pumpAndSettle();

      expect(find.text('No recipes found'), findsNothing);
      expect(
        find.text(_countLabel(state.recipes.length, state.recipes.length)),
        findsOneWidget,
      );
      final field = tester.widget<TextField>(
        find.byKey(const Key('explore_search_field')),
      );
      expect(field.controller?.text, isEmpty);
    });

    testWidgets('the search field clear button empties the query',
        (tester) async {
      final state = await _pumpApp(tester);
      await _tapNav(tester, 'explore');

      await _pumpSearch(tester, 'dosa');
      expect(find.byTooltip('Clear search'), findsOneWidget);

      await tester.tap(find.byTooltip('Clear search'));
      await tester.pumpAndSettle();

      expect(
        find.text(_countLabel(state.recipes.length, state.recipes.length)),
        findsOneWidget,
      );
      expect(find.byTooltip('Clear search'), findsNothing);
    });

    testWidgets('category, region and diet chips combine and clear',
        (tester) async {
      final state = await _pumpApp(tester);
      await _tapNav(tester, 'explore');

      final categoryChip = find.byKey(
        const ValueKey<String>('explore_category_sweets'),
      );
      await tester.ensureVisible(categoryChip);
      await tester.pumpAndSettle();
      await tester.tap(categoryChip);
      await tester.pumpAndSettle();

      var expected = RecipeQuery.filter(
        recipes: state.recipes,
        categoryId: SampleCategories.sweets,
      );
      expect(expected, isNotEmpty);
      expect(
        find.text(_countLabel(expected.length, state.recipes.length)),
        findsOneWidget,
      );

      final regionChip = find.byKey(
        const ValueKey<String>('explore_region_Karnataka'),
      );
      await tester.ensureVisible(regionChip);
      await tester.pumpAndSettle();
      await tester.tap(regionChip);
      await tester.pumpAndSettle();

      expected = RecipeQuery.filter(
        recipes: state.recipes,
        categoryId: SampleCategories.sweets,
        region: 'Karnataka',
      );
      expect(expected, isNotEmpty);
      expect(
        find.text(_countLabel(expected.length, state.recipes.length)),
        findsOneWidget,
      );
      expect(find.text('Clear all (2)'), findsOneWidget);

      final dietChip = find.byKey(
        const ValueKey<String>('explore_diet_vegetarian'),
      );
      await tester.ensureVisible(dietChip);
      await tester.pumpAndSettle();
      await tester.tap(dietChip);
      await tester.pumpAndSettle();

      expected = RecipeQuery.filter(
        recipes: state.recipes,
        categoryId: SampleCategories.sweets,
        region: 'Karnataka',
        dietary: DietaryFilter.vegetarian,
      );
      expect(
        find.text(_countLabel(expected.length, state.recipes.length)),
        findsOneWidget,
      );
      expect(find.text('Clear all (3)'), findsOneWidget);

      await tester.tap(find.byKey(const Key('explore_clear_filters')));
      await tester.pumpAndSettle();

      expect(
        find.text(_countLabel(state.recipes.length, state.recipes.length)),
        findsOneWidget,
      );
      expect(find.byKey(const Key('explore_clear_filters')), findsNothing);
    });

    testWidgets('diet filter chips partition results', (tester) async {
      final state = await _pumpApp(tester);
      await _tapNav(tester, 'explore');

      final dietChip = find.byKey(
        const ValueKey<String>('explore_diet_nonVegetarian'),
      );
      await tester.ensureVisible(dietChip);
      await tester.pumpAndSettle();
      await tester.tap(dietChip);
      await tester.pumpAndSettle();

      expect(
        find.text(
          _countLabel(state.nonVegetarianCount, state.recipes.length),
        ),
        findsOneWidget,
      );
    });

    testWidgets('sort menu changes the first recipe in the grid',
        (tester) async {
      final state = await _pumpApp(tester);
      await _tapNav(tester, 'explore');

      final featuredFirst = RecipeQuery.sortRecipes(
        state.recipes,
        RecipeSortOption.featured,
      ).first;
      var cards = tester.widgetList<RecipeCard>(find.byType(RecipeCard)).toList();
      expect(
        (cards.first.key! as ValueKey<String>).value,
        'explore_recipe_${featuredFirst.id}',
      );

      await tester.tap(find.byKey(const Key('explore_sort_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Name A–Z'));
      await tester.pumpAndSettle();

      final azFirst = RecipeQuery.sortRecipes(
        state.recipes,
        RecipeSortOption.nameAZ,
      ).first;
      expect(find.text('Name A–Z'), findsOneWidget);
      cards = tester.widgetList<RecipeCard>(find.byType(RecipeCard)).toList();
      expect(
        (cards.first.key! as ValueKey<String>).value,
        'explore_recipe_${azFirst.id}',
      );

      await tester.tap(find.byKey(const Key('explore_sort_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Quickest first'));
      await tester.pumpAndSettle();

      final quickestFirst = RecipeQuery.sortRecipes(
        state.recipes,
        RecipeSortOption.quickest,
      ).first;
      cards = tester.widgetList<RecipeCard>(find.byType(RecipeCard)).toList();
      expect(
        (cards.first.key! as ValueKey<String>).value,
        'explore_recipe_${quickestFirst.id}',
      );
    });
  });

  group('Categories screen', () {
    testWidgets('lists all nine categories and opens a filtered Explore view',
        (tester) async {
      final state = await _pumpApp(tester);
      await _tapNav(tester, 'categories');

      expect(find.byKey(const Key('categories_title')), findsOneWidget);
      expect(
        find.textContaining('Browse 9 collections across 27 recipes'),
        findsOneWidget,
      );

      final scrollable = _verticalScrollable('categories_scroll');
      for (final category in SampleCategories.all) {
        final card = find.byKey(
          ValueKey<String>('category_card_${category.id}'),
        );
        await tester.scrollUntilVisible(
          card,
          160,
          scrollable: scrollable,
        );
        expect(card, findsOneWidget, reason: category.id);
      }

      final sweetsCard = find.byKey(
        const ValueKey<String>('category_card_sweets'),
      );
      await tester.scrollUntilVisible(sweetsCard, -160, scrollable: scrollable);
      await tester.pumpAndSettle();
      await tester.tap(sweetsCard);
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('explore_title')), findsOneWidget);
      final chip = tester.widget<CategoryChip>(
        find.byKey(const ValueKey<String>('explore_category_sweets')),
      );
      expect(chip.selected, isTrue);
      expect(
        find.text(
          _countLabel(
            state.recipeCountForCategory(SampleCategories.sweets),
            state.recipes.length,
          ),
        ),
        findsOneWidget,
      );
    });
  });

  group('Favourites and details', () {
    testWidgets('favouriting from Explore persists to the Favourites tab',
        (tester) async {
      final state = await _pumpApp(tester);
      await _tapNav(tester, 'explore');
      await _pumpSearch(tester, 'gulab');

      final card = find.byKey(const ValueKey<String>('explore_recipe_gulab_jamun'));
      expect(card, findsOneWidget);

      final heart = find.descendant(
        of: card,
        matching: find.byTooltip('Add Gulab Jamun to favourites'),
      );
      expect(heart, findsOneWidget);
      await tester.tap(heart);
      await tester.pumpAndSettle();

      expect(state.isFavourite('gulab_jamun'), isTrue);
      expect(
        find.descendant(
          of: card,
          matching: find.byTooltip('Remove Gulab Jamun from favourites'),
        ),
        findsOneWidget,
      );

      await _tapNav(tester, 'favourites');
      expect(
        find.byKey(const ValueKey<String>('favourite_recipe_gulab_jamun')),
        findsOneWidget,
      );
      expect(find.text('1 saved recipe kept on this device'), findsOneWidget);

      final removeHeart = find.descendant(
        of: find.byKey(const ValueKey<String>('favourite_recipe_gulab_jamun')),
        matching: find.byTooltip('Remove Gulab Jamun from favourites'),
      );
      await tester.tap(removeHeart);
      await tester.pumpAndSettle();

      expect(state.favouriteIds, isEmpty);
      expect(find.text('No favourites yet'), findsOneWidget);

      await tester.tap(find.text('Explore recipes'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('explore_title')), findsOneWidget);
      expect(
        find.text(_countLabel(state.recipes.length, state.recipes.length)),
        findsOneWidget,
      );
    });

    testWidgets('favourites clear-all asks for confirmation and can cancel',
        (tester) async {
      final state = await _pumpApp(tester);
      await state.toggleFavourite('gulab_jamun');
      await state.toggleFavourite('masala_dosa');
      await _tapNav(tester, 'favourites');

      expect(find.text('2 saved recipes kept on this device'), findsOneWidget);

      await tester.tap(find.byKey(const Key('favourites_clear_all')));
      await tester.pumpAndSettle();
      expect(find.text('Clear all favourites?'), findsOneWidget);

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(state.favouriteIds, hasLength(2));
      expect(find.text('Clear all favourites?'), findsNothing);

      await tester.tap(find.byKey(const Key('favourites_clear_all')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('confirm_clear_favourites')));
      await tester.pumpAndSettle();

      expect(state.favouriteIds, isEmpty);
      expect(find.text('No favourites yet'), findsOneWidget);
    });

    testWidgets('saved recipes appear in the Home favourites section',
        (tester) async {
      final state = await _pumpApp(tester);
      expect(find.byKey(const Key('home_favourites_prompt')), findsOneWidget);

      await state.toggleFavourite('gulab_jamun');
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('home_favourites_prompt')), findsNothing);
      expect(find.byKey(const Key('home_favourites_list')), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('home_favourite_gulab_jamun')),
        findsOneWidget,
      );
      expect(find.text('1 saved recipe on this device'), findsOneWidget);
    });

    testWidgets('recipe details shows info, checklist and favourite toggle',
        (tester) async {
      final state = await _pumpApp(tester);
      final recipe = state.recipeById('masala_dosa')!;

      await _tapNav(tester, 'explore');
      await _pumpSearch(tester, 'masala dosa');
      final resultCard = find.byKey(
        const ValueKey<String>('explore_recipe_masala_dosa'),
      );
      await tester.ensureVisible(resultCard);
      await tester.pumpAndSettle();
      await tester.tap(resultCard);
      await tester.pumpAndSettle();

      expect(find.byType(RecipeDetailsScreen), findsOneWidget);
      expect(find.text(recipe.name), findsOneWidget);
      expect(find.text(recipe.description), findsOneWidget);
      expect(find.text(recipe.culturalOrigin), findsOneWidget);
      expect(find.text('Cultural roots'), findsOneWidget);
      expect(find.text('Prep time'), findsOneWidget);
      expect(find.text('Cook time'), findsOneWidget);
      expect(find.text('Serves'), findsOneWidget);
      expect(
        find.text('${recipe.instructions.length} simple steps'),
        findsOneWidget,
      );
      for (final tip in recipe.cookingTips) {
        expect(find.text(tip), findsOneWidget);
      }
      for (final step in recipe.instructions) {
        expect(find.text(step), findsOneWidget);
      }

      expect(find.text('0 of ${recipe.ingredients.length} ready'), findsOneWidget);
      final firstIngredient = find.byKey(
        const ValueKey<String>('ingredient_checkbox_0'),
      );
      await tester.ensureVisible(firstIngredient);
      await tester.pumpAndSettle();
      await tester.tap(firstIngredient);
      await tester.pumpAndSettle();

      expect(
        tester.widget<CheckboxListTile>(firstIngredient).value,
        isTrue,
      );
      expect(find.text('1 of ${recipe.ingredients.length} ready'), findsOneWidget);
      expect(find.text('Reset'), findsOneWidget);

      final resetButton = find.text('Reset');
      await tester.ensureVisible(resetButton);
      await tester.pumpAndSettle();
      await tester.tap(resetButton);
      await tester.pumpAndSettle();
      expect(tester.widget<CheckboxListTile>(firstIngredient).value, isFalse);
      expect(find.text('0 of ${recipe.ingredients.length} ready'), findsOneWidget);

      final favouriteButton = find.byKey(const Key('details_favourite_button'));
      await tester.ensureVisible(favouriteButton);
      await tester.pumpAndSettle();
      expect(find.text('Add to favourites'), findsOneWidget);

      await tester.tap(favouriteButton);
      await tester.pumpAndSettle();
      expect(state.isFavourite('masala_dosa'), isTrue);
      expect(find.text('Saved to favourites'), findsOneWidget);

      await tester.tap(favouriteButton);
      await tester.pumpAndSettle();
      expect(state.isFavourite('masala_dosa'), isFalse);
      expect(find.text('Add to favourites'), findsOneWidget);

      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(find.byType(RecipeDetailsScreen), findsNothing);
      expect(find.byKey(const Key('explore_title')), findsOneWidget);
    });

    testWidgets('details screen favourite action works from the app bar',
        (tester) async {
      final state = await _pumpApp(tester);

      await tester.tap(
        find.byKey(const ValueKey<String>('home_featured_masala_dosa')),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Add Masala Dosa to favourites'));
      await tester.pumpAndSettle();

      expect(state.isFavourite('masala_dosa'), isTrue);
      expect(find.byTooltip('Remove Masala Dosa from favourites'), findsOneWidget);
    });
  });

  group('Settings screen', () {
    testWidgets('theme selector switches between Dark, Light and System',
        (tester) async {
      final state = await _pumpApp(tester);
      await _tapNav(tester, 'settings');

      final status = find.byKey(const Key('settings_theme_status'));
      expect(tester.widget<Text>(status).data, contains('Following your device'));

      await tester.tap(find.text('Dark'));
      await tester.pumpAndSettle();
      expect(state.themeMode, ThemeMode.dark);
      expect(tester.widget<Text>(status).data, 'Dark theme is active.');
      expect(
        Theme.of(tester.element(find.byKey(const Key('settings_title'))))
            .brightness,
        Brightness.dark,
      );
      expect(
        tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
        ThemeMode.dark,
      );

      await tester.tap(find.text('Light'));
      await tester.pumpAndSettle();
      expect(state.themeMode, ThemeMode.light);
      expect(tester.widget<Text>(status).data, 'Light theme is active.');
      expect(
        Theme.of(tester.element(find.byKey(const Key('settings_title'))))
            .brightness,
        Brightness.light,
      );

      await tester.tap(find.text('System'));
      await tester.pumpAndSettle();
      expect(state.themeMode, ThemeMode.system);
      expect(tester.widget<Text>(status).data, contains('Following your device'));
    });

    testWidgets('a saved dark theme is restored on launch', (tester) async {
      final state = await _newState(
        preferences: <String, Object>{
          SettingsRepository.themeModeKey: 'dark',
        },
      );
      await _pumpApp(tester, state: state);

      expect(state.themeMode, ThemeMode.dark);
      expect(
        tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
        ThemeMode.dark,
      );
      expect(
        Theme.of(tester.element(find.byKey(const Key('home_greeting'))))
            .brightness,
        Brightness.dark,
      );
    });

    testWidgets('about, offline and dataset sheets show accurate information',
        (tester) async {
      final state = await _pumpApp(tester);
      await _tapNav(tester, 'settings');

      final aboutTile = find.byKey(const Key('settings_about_tile'));
      await tester.ensureVisible(aboutTile);
      await tester.pumpAndSettle();
      await tester.tap(aboutTile);
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.text('Cookiva'), findsOneWidget);
      expect(find.text('Version 1.0.0 (build 1)'), findsNWidgets(2));
      expect(find.textContaining('offline-first culture and heritage'), findsOneWidget);
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);

      final offlineTile = find.byKey(const Key('settings_offline_tile'));
      await tester.ensureVisible(offlineTile);
      await tester.pumpAndSettle();
      await tester.tap(offlineTile);
      await tester.pumpAndSettle();

      expect(find.text('Offline & privacy'), findsOneWidget);
      expect(
        find.text(
          'Storage: ${state.recipes.length} recipes, ${state.categories.length} categories and 0 saved favourites stored locally.',
        ),
        findsOneWidget,
      );
      expect(find.textContaining('works completely offline'), findsOneWidget);
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();
      expect(find.text('Offline & privacy'), findsNothing);

      final datasetTile = find.byKey(const Key('settings_dataset_tile'));
      await tester.ensureVisible(datasetTile);
      await tester.pumpAndSettle();
      await tester.tap(datasetTile);
      await tester.pumpAndSettle();

      expect(find.text('Curated sample dataset'), findsNWidgets(2));
      expect(
        find.textContaining('${state.recipes.length} recipes across 9 categories'),
        findsOneWidget,
      );
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();
      expect(find.text('Curated sample dataset'), findsOneWidget);
    });

    testWidgets('clear all favourites from Settings can be confirmed',
        (tester) async {
      final state = await _pumpApp(
        tester,
        preferences: <String, Object>{
          PreferencesRecipeRepository.favouritesKey: <String>['gulab_jamun'],
        },
      );
      await _tapNav(tester, 'settings');

      final clearTile = find.byKey(const Key('settings_clear_favourites'));
      await tester.ensureVisible(clearTile);
      await tester.pumpAndSettle();
      expect(find.text('Remove 1 saved recipe from this device'), findsOneWidget);

      await tester.tap(clearTile);
      await tester.pumpAndSettle();
      expect(find.text('Clear all favourites?'), findsOneWidget);
      await tester.tap(find.byKey(const Key('confirm_clear_favourites')));
      await tester.pumpAndSettle();

      expect(state.favouriteIds, isEmpty);
      expect(find.text('No favourites saved yet'), findsOneWidget);
    });
  });
}

class _FlakyRepository implements RecipeRepository {
  _FlakyRepository(this._delegate);

  final RecipeRepository _delegate;
  bool shouldFail = true;

  @override
  Future<void> initialize() async {
    if (shouldFail) throw StateError('simulated storage failure');
    await _delegate.initialize();
  }

  @override
  Future<void> clearFavourites() => _delegate.clearFavourites();

  @override
  Future<List<RecipeCategory>> getCategories() => _delegate.getCategories();

  @override
  Future<Set<String>> getFavouriteIds() => _delegate.getFavouriteIds();

  @override
  Future<List<Recipe>> getRecipes() => _delegate.getRecipes();

  @override
  Future<void> setFavourite(String recipeId, bool isFavourite) =>
      _delegate.setFavourite(recipeId, isFavourite);
}
