import 'package:cookiva/app.dart';
import 'package:cookiva/core/theme/app_theme.dart';
import 'package:cookiva/data/repositories/planner_repository.dart';
import 'package:cookiva/data/repositories/recipe_repository.dart';
import 'package:cookiva/features/cooking/cooking_mode_screen.dart';
import 'package:cookiva/features/heritage/heritage_stories_screen.dart';
import 'package:cookiva/features/planner/meal_planner_screen.dart';
import 'package:cookiva/features/recipes/recipe_details_screen.dart';
import 'package:cookiva/models/meal_plan.dart';
import 'package:cookiva/services/cookiva_scope.dart';
import 'package:cookiva/services/cookiva_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<({CookivaState state, SharedPreferences prefs})> _createState({
  Map<String, Object> preferences = const <String, Object>{},
}) async {
  SharedPreferences.setMockInitialValues(preferences);
  final prefs = await SharedPreferences.getInstance();
  final state = CookivaState(
    recipeRepository: PreferencesRecipeRepository(preferences: prefs),
    plannerRepository: PreferencesPlannerRepository(preferences: prefs),
  );
  await state.initialize();
  return (state: state, prefs: prefs);
}

Future<({CookivaState state, SharedPreferences prefs})> _pumpApp(
  WidgetTester tester, {
  Map<String, Object> preferences = const <String, Object>{},
  ThemeMode? themeMode,
}) async {
  final created = await _createState(preferences: preferences);
  if (themeMode != null) {
    await created.state.setThemeMode(themeMode);
  }
  await tester.pumpWidget(
    CookivaApp(
      state: created.state,
      splashDuration: const Duration(milliseconds: 200),
    ),
  );
  await tester.pump(const Duration(milliseconds: 250));
  await tester.pumpAndSettle();
  return created;
}

Future<void> _pumpDirect(
  WidgetTester tester,
  CookivaState state,
  Widget home, {
  ThemeMode themeMode = ThemeMode.light,
}) async {
  await tester.pumpWidget(
    CookivaScope(
      state: state,
      child: MaterialApp(
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: themeMode,
        home: home,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _tapEnsure(
  WidgetTester tester,
  Finder finder, {
  bool settle = true,
}) async {
  expect(finder, findsOneWidget);
  await tester.ensureVisible(finder);
  await tester.pump();
  await tester.tap(finder);
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
  }
}

Finder _listScrollable(Key listKey) {
  return find
      .descendant(
        of: find.byKey(listKey),
        matching: find.byType(Scrollable),
      )
      .first;
}

Future<void> _revealInList(
  WidgetTester tester,
  Finder finder,
  Key listKey,
) async {
  if (finder.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      finder,
      220,
      scrollable: _listScrollable(listKey),
    );
  }
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
}

Future<void> _revealAndTapInList(
  WidgetTester tester,
  Finder finder,
  Key listKey,
) async {
  await _revealInList(tester, finder, listKey);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _scrollListToTop(WidgetTester tester, Key listKey) async {
  await tester.drag(find.byKey(listKey), const Offset(0, 1600));
  await tester.pumpAndSettle();
}

Future<void> _expectPlannerWeekSummary(
  WidgetTester tester,
  String text,
) async {
  final summary = find.byKey(const Key('planner_week_summary'));
  await _revealInList(tester, summary, const Key('planner_scroll'));
  expect(tester.widget<Text>(summary).data, text);
}

MealPlanEntry _entry(DateTime date, MealSlot slot, String recipeId) {
  return MealPlanEntry(date: date, slot: slot, recipeId: recipeId);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Home quick actions', () {
    testWidgets('open meal planner, shopping list and heritage stories',
        (tester) async {
      await _pumpApp(tester);

      expect(find.byKey(const Key('home_quick_actions')), findsOneWidget);
      expect(find.text('Meal planner'), findsOneWidget);
      expect(find.text('Shopping list'), findsOneWidget);
      expect(find.text('Heritage stories'), findsOneWidget);

      await _tapEnsure(tester, find.byKey(const Key('home_quick_planner')));
      expect(find.byKey(const Key('planner_title')), findsOneWidget);
      expect(find.byType(MealPlannerScreen), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();

      await _tapEnsure(tester, find.byKey(const Key('home_quick_shopping')));
      expect(find.byKey(const Key('shopping_title')), findsOneWidget);
      expect(find.byKey(const Key('shopping_empty_state')), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();

      await _tapEnsure(tester, find.byKey(const Key('home_quick_heritage')));
      expect(find.byKey(const Key('heritage_stories_title')), findsOneWidget);
      expect(find.byKey(const Key('heritage_disclaimer')), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('home_greeting')), findsOneWidget);
    });
  });

  group('Recipe details upgrades', () {
    testWidgets('servings stepper scales ingredients, clamps and resets',
        (tester) async {
      final created = await _createState();
      final state = created.state;
      final recipe = state.recipeById('kanda_poha')!;
      await _pumpDirect(tester, state, const RecipeDetailsScreen(recipeId: 'kanda_poha'));

      String ingredientText(int index) {
        return tester
            .widget<Text>(find.byKey(ValueKey<String>('ingredient_text_$index')))
            .data!;
      }

      String servingsValue() {
        return tester.widget<Text>(find.byKey(const Key('servings_value'))).data!;
      }

      expect(find.text('Cultural roots'), findsOneWidget);
      expect(find.text(recipe.culturalOrigin), findsOneWidget);
      expect(find.text('Heritage & story'), findsOneWidget);
      expect(find.byKey(const Key('heritage_disclaimer')), findsOneWidget);
      expect(servingsValue(), '2');
      expect(ingredientText(0), '2 cups thick poha (flattened rice)');
      expect(ingredientText(10), 'Juice of half a lemon');
      expect(find.byKey(const Key('servings_reset')), findsNothing);
      expect(find.byKey(const Key('ingredients_scaled_note')), findsNothing);

      await _tapEnsure(tester, find.byKey(const Key('servings_increase')));
      expect(servingsValue(), '3');
      expect(ingredientText(0), '3 cups thick poha (flattened rice)');
      expect(ingredientText(10), 'Juice of half a lemon');
      expect(find.byKey(const Key('ingredients_scaled_note')), findsOneWidget);
      expect(find.byKey(const Key('servings_reset')), findsOneWidget);
      expect(find.text('Original (2)'), findsOneWidget);

      await _tapEnsure(tester, find.byKey(const Key('servings_reset')));
      expect(servingsValue(), '2');
      expect(ingredientText(0), '2 cups thick poha (flattened rice)');
      expect(find.byKey(const Key('servings_reset')), findsNothing);

      await _tapEnsure(tester, find.byKey(const Key('servings_decrease')));
      expect(servingsValue(), '1');
      expect(ingredientText(0), '1 cup thick poha (flattened rice)');
      final decreaseButton = tester.widget<IconButton>(
        find.byKey(const Key('servings_decrease')),
      );
      expect(decreaseButton.onPressed, isNull);

      for (var i = 0; i < 15; i++) {
        await tester.tap(find.byKey(const Key('servings_increase')));
        await tester.pump();
      }
      await tester.pumpAndSettle();
      expect(servingsValue(), '12');
      final increaseButton = tester.widget<IconButton>(
        find.byKey(const Key('servings_increase')),
      );
      expect(increaseButton.onPressed, isNull);
      expect(ingredientText(10), 'Juice of half a lemon');

      // The ingredient checklist still owns the only plain `Reset` label.
      final firstCheckbox = find.byKey(
        const ValueKey<String>('ingredient_checkbox_0'),
      );
      await _tapEnsure(tester, firstCheckbox);
      expect(find.text('Reset'), findsOneWidget);
      expect(find.byKey(const Key('servings_reset')), findsOneWidget);
    });

    testWidgets('action row opens share, cooking, planning and story',
        (tester) async {
      final created = await _createState();
      final state = created.state;
      await _pumpDirect(
        tester,
        state,
        const RecipeDetailsScreen(recipeId: 'masala_dosa'),
      );

      await _tapEnsure(
        tester,
        find.byKey(const Key('details_share_action_button')),
      );
      expect(find.byKey(const Key('share_sheet_title')), findsOneWidget);
      await _tapEnsure(tester, find.byKey(const Key('share_sheet_close')));
      expect(find.byKey(const Key('share_sheet_title')), findsNothing);

      await _tapEnsure(
        tester,
        find.byKey(const Key('details_start_cooking_button')),
      );
      expect(find.byType(CookingModeScreen), findsOneWidget);
      expect(find.text('Step 1 of 8'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(CookingModeScreen), findsNothing);

      await _tapEnsure(
        tester,
        find.byKey(const Key('details_plan_meal_button')),
      );
      expect(find.byKey(const Key('plan_meal_sheet_title')), findsOneWidget);
      await _tapEnsure(
        tester,
        find.byKey(const ValueKey<String>('plan_meal_slot_breakfast')),
      );
      await _tapEnsure(tester, find.byKey(const Key('plan_meal_confirm')));
      final today = MealPlanDate.today();
      expect(
        state.mealEntryFor(today, MealSlot.breakfast)?.recipeId,
        'masala_dosa',
      );
      expect(find.text('Masala Dosa saved to your meal plan.'), findsOneWidget);
      final savedPlan = created.prefs.getString(
        PreferencesPlannerRepository.mealPlanKey,
      );
      expect(savedPlan, contains('masala_dosa'));

      await _tapEnsure(
        tester,
        find.byKey(const Key('details_heritage_button')),
      );
      expect(find.byKey(const Key('heritage_story_scroll')), findsOneWidget);
      expect(find.byKey(const Key('heritage_story_title')), findsOneWidget);
      expect(find.text('Karnataka — Heritage & story'), findsOneWidget);
      expect(find.byKey(const Key('heritage_disclaimer')), findsOneWidget);

      await _revealAndTapInList(
        tester,
        find.byKey(const ValueKey<String>('heritage_recipe_masala_dosa')),
        const Key('heritage_story_scroll'),
      );
      expect(find.byType(RecipeDetailsScreen), findsOneWidget);
      expect(find.text('Masala Dosa'), findsOneWidget);
      expect(find.text('Cultural roots'), findsOneWidget);
    });

    testWidgets('plan meal sheet explains replacement and handles repeat',
        (tester) async {
      final created = await _createState();
      final state = created.state;
      final today = MealPlanDate.today();
      await state.planMeal(_entry(today, MealSlot.dinner, 'idli_sambar'));
      await _pumpDirect(
        tester,
        state,
        const RecipeDetailsScreen(recipeId: 'masala_dosa'),
      );

      await _tapEnsure(
        tester,
        find.byKey(const Key('details_plan_meal_button')),
      );
      expect(find.byKey(const Key('plan_meal_replace_note')), findsOneWidget);
      expect(
        find.textContaining('This will replace Idli with Sambar in dinner'),
        findsOneWidget,
      );
      expect(find.text('Replace meal'), findsOneWidget);

      await _tapEnsure(tester, find.byKey(const Key('plan_meal_confirm')));
      expect(
        state.mealEntryFor(today, MealSlot.dinner)?.recipeId,
        'masala_dosa',
      );
      expect(state.plannedMealCount, 1);

      await _tapEnsure(
        tester,
        find.byKey(const Key('details_plan_meal_button')),
      );
      expect(find.byKey(const Key('plan_meal_replace_note')), findsOneWidget);
      expect(
        find.textContaining('Masala Dosa is already planned for dinner'),
        findsOneWidget,
      );
      expect(find.text('Keep this meal'), findsOneWidget);
      await _tapEnsure(tester, find.byKey(const Key('plan_meal_confirm')));
      expect(
        state.mealEntryFor(today, MealSlot.dinner)?.recipeId,
        'masala_dosa',
      );
    });
  });

  group('Meal planner UI', () {
    testWidgets('adds, replaces, removes and navigates weeks with persistence',
        (tester) async {
      final created = await _pumpApp(tester);
      final state = created.state;
      final prefs = created.prefs;
      final today = MealPlanDate.today();

      await _tapEnsure(tester, find.byKey(const Key('home_quick_planner')));
      expect(find.byKey(const Key('planner_title')), findsOneWidget);
      await _expectPlannerWeekSummary(tester, '0 meals planned this week');
      await _scrollListToTop(tester, const Key('planner_scroll'));

      // Seven Monday-start day chips exist.
      final weekDays = MealPlanDate.weekDays(today);
      expect(weekDays, hasLength(7));
      for (final day in weekDays) {
        expect(
          find.byKey(ValueKey<String>('planner_day_${MealPlanDate.key(day)}')),
          findsOneWidget,
        );
      }

      await _revealInList(
        tester,
        find.byKey(const ValueKey<String>('planner_slot_snacks')),
        const Key('planner_scroll'),
      );
      expect(find.byKey(const ValueKey<String>('planner_slot_snacks')),
          findsOneWidget);
      await _scrollListToTop(tester, const Key('planner_scroll'));

      // Add a recipe to breakfast through the searchable picker.
      await _tapEnsure(
        tester,
        find.byKey(const ValueKey<String>('planner_add_breakfast')),
      );
      expect(find.text('Choose a recipe'), findsOneWidget);
      await tester.enterText(
        find.byKey(const Key('planner_recipe_search')),
        'dosa',
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('planner_pick_masala_dosa')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('planner_pick_idli_sambar')),
        findsNothing,
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('planner_pick_masala_dosa')),
      );
      await tester.pumpAndSettle();

      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey<String>('planner_slot_recipe_breakfast')),
            )
            .data,
        'Masala Dosa',
      );
      await _expectPlannerWeekSummary(tester, '1 meal planned this week');
      expect(
        prefs.getString(PreferencesPlannerRepository.mealPlanKey),
        contains('masala_dosa'),
      );

      // Replace the occupied slot with a different recipe.
      await _tapEnsure(
        tester,
        find.byKey(const ValueKey<String>('planner_change_breakfast')),
      );
      expect(find.text('Change recipe'), findsOneWidget);
      await tester.enterText(
        find.byKey(const Key('planner_recipe_search')),
        'idli',
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('planner_pick_idli_sambar')),
      );
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey<String>('planner_slot_recipe_breakfast')),
            )
            .data,
        'Idli with Sambar',
      );
      await _expectPlannerWeekSummary(tester, '1 meal planned this week');

      // Search with no results shows a friendly empty message; closing the
      // sheet keeps the existing meal.
      await _tapEnsure(
        tester,
        find.byKey(const ValueKey<String>('planner_change_breakfast')),
      );
      await tester.enterText(
        find.byKey(const Key('planner_recipe_search')),
        'zzzz-no-such-dish',
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('planner_picker_empty')), findsOneWidget);
      await tester.tap(find.byTooltip('Close recipe picker'));
      await tester.pumpAndSettle();
      expect(find.text('Choose a recipe'), findsNothing);
      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey<String>('planner_slot_recipe_breakfast')),
            )
            .data,
        'Idli with Sambar',
      );

      // Remove the planned meal.
      await _tapEnsure(
        tester,
        find.byKey(const ValueKey<String>('planner_remove_breakfast')),
      );
      expect(
        find.byKey(const ValueKey<String>('planner_slot_recipe_breakfast')),
        findsNothing,
      );
      await _expectPlannerWeekSummary(tester, '0 meals planned this week');
      expect(
        prefs.getString(PreferencesPlannerRepository.mealPlanKey),
        isNot(contains('idli_sambar')),
      );

      // Choose tomorrow from the day strip and plan lunch there.
      await _scrollListToTop(tester, const Key('planner_scroll'));
      final tomorrow = MealPlanDate.addDays(today, 1);
      await tester.tap(
        find.byKey(ValueKey<String>('planner_day_${MealPlanDate.key(tomorrow)}')),
      );
      await tester.pumpAndSettle();
      expect(find.text(MealPlanDate.formatDayLong(tomorrow)), findsOneWidget);
      await _revealInList(
        tester,
        find.byKey(const ValueKey<String>('planner_add_lunch')),
        const Key('planner_scroll'),
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('planner_add_lunch')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Choose a recipe'), findsOneWidget);
      await tester.enterText(
        find.byKey(const Key('planner_recipe_search')),
        'kanda',
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('planner_pick_kanda_poha')),
      );
      await tester.pumpAndSettle();

      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey<String>('planner_slot_recipe_lunch')),
            )
            .data,
        'Kanda Poha',
      );
      await _expectPlannerWeekSummary(tester, '1 meal planned this week');

      // Week navigation moves both the week label and selected day.
      await _scrollListToTop(tester, const Key('planner_scroll'));
      final selectedWeekStart = MealPlanDate.weekStart(tomorrow);
      expect(
        tester.widget<Text>(find.byKey(const Key('planner_week_range'))).data,
        MealPlanDate.formatWeekRange(selectedWeekStart),
      );
      await _tapEnsure(tester, find.byKey(const Key('planner_next_week')));
      expect(
        tester.widget<Text>(find.byKey(const Key('planner_week_range'))).data,
        MealPlanDate.formatWeekRange(MealPlanDate.addDays(selectedWeekStart, 7)),
      );
      expect(
        tester.widget<Text>(find.byKey(const Key('planner_selected_day'))).data,
        MealPlanDate.formatDayLong(MealPlanDate.addDays(tomorrow, 7)),
      );
      await _tapEnsure(tester, find.byKey(const Key('planner_prev_week')));
      await _tapEnsure(tester, find.byKey(const Key('planner_prev_week')));
      expect(
        tester.widget<Text>(find.byKey(const Key('planner_week_range'))).data,
        MealPlanDate.formatWeekRange(
          MealPlanDate.addDays(selectedWeekStart, -7),
        ),
      );
      await _tapEnsure(tester, find.byKey(const Key('planner_today_button')));
      expect(
        tester.widget<Text>(find.byKey(const Key('planner_selected_day'))).data,
        MealPlanDate.formatDayLong(today),
      );
      await _scrollListToTop(tester, const Key('planner_scroll'));
      expect(
        tester.widget<Text>(find.byKey(const Key('planner_week_range'))).data,
        MealPlanDate.formatWeekRange(MealPlanDate.weekStart(today)),
      );

      // The saved plan contains tomorrow's lunch.
      expect(
        state.mealEntryFor(tomorrow, MealSlot.lunch)?.recipeId,
        'kanda_poha',
      );
      final stored = prefs.getString(PreferencesPlannerRepository.mealPlanKey)!;
      expect(stored, contains('kanda_poha'));
      expect(stored, contains(MealPlanDate.key(tomorrow)));
    });
  });

  group('Shopping list UI', () {
    testWidgets('auto-generates and supports manual, check, regenerate, clear',
        (tester) async {
      final created = await _pumpApp(tester);
      final state = created.state;
      final today = MealPlanDate.today();
      final tomorrow = MealPlanDate.addDays(today, 1);
      await state.planMeal(_entry(today, MealSlot.lunch, 'masala_dosa'));
      await state.planMeal(_entry(tomorrow, MealSlot.dinner, 'kanda_poha'));
      await tester.pumpAndSettle();

      expect(state.shoppingItems, isEmpty);
      await _tapEnsure(tester, find.byKey(const Key('home_quick_shopping')));
      expect(find.byKey(const Key('shopping_title')), findsOneWidget);
      expect(state.shoppingItems, isNotEmpty);
      expect(find.byKey(const Key('shopping_list')), findsOneWidget);

      final total = state.shoppingItems.length;
      expect(
        tester.widget<Text>(find.byKey(const Key('shopping_summary'))).data,
        '$total to buy • 0 checked',
      );
      expect(state.shoppingItems.any((item) => item.autoKey == 'raw:kanda_poha:13'),
          isTrue);

      // Toggle the first auto item through the checklist.
      final firstItem = state.shoppingItems.first;
      final firstKey = ValueKey<String>('shopping_item_${firstItem.id}');
      await _revealAndTapInList(
        tester,
        find.byKey(firstKey),
        const Key('shopping_list'),
      );
      expect(
        state.shoppingItems.firstWhere((item) => item.id == firstItem.id).isChecked,
        isTrue,
      );
      expect(find.byKey(const Key('shopping_clear_checked_button')),
          findsOneWidget);

      // Also check the shared salt item so we can verify regeneration keeps it.
      await state.toggleShoppingItem('auto:text:salt to taste');
      await tester.pumpAndSettle();
      expect(
        state.shoppingItems
            .firstWhere((item) => item.id == 'auto:text:salt to taste')
            .isChecked,
        isTrue,
      );

      // Add a manual item (header is pinned above the scrolling list).
      await tester.enterText(
        find.byKey(const Key('shopping_manual_field')),
        '  Mangoes  ',
      );
      await _tapEnsure(
        tester,
        find.byKey(const Key('shopping_add_manual_button')),
      );
      final manual = state.shoppingItems.firstWhere((item) => item.isManual);
      expect(manual.text, 'Mangoes');
      expect(manual.category.name, 'fruits');
      expect(manual.isChecked, isFalse);
      expect(
        tester.widget<Text>(find.byKey(const Key('shopping_summary'))).data,
        '${total - 1} to buy • 2 checked',
      );

      // Remove the second planned meal, then regenerate with confirmation.
      await state.removeMeal(tomorrow, MealSlot.dinner);
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('shopping_regenerate_button')));
      await tester.pumpAndSettle();
      expect(find.text('Regenerate shopping list?'), findsOneWidget);
      await tester.tap(find.byKey(const Key('cancel_regenerate_shopping')));
      await tester.pumpAndSettle();
      expect(find.text('Regenerate shopping list?'), findsNothing);
      expect(state.shoppingItems.any((item) => item.autoKey == 'raw:kanda_poha:13'),
          isTrue);

      await tester.tap(find.byKey(const Key('shopping_regenerate_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('confirm_regenerate_shopping')));
      await tester.pumpAndSettle();
      expect(
        find.text('Shopping list refreshed from your meal plan.'),
        findsOneWidget,
      );
      expect(state.shoppingItems.any((item) => item.autoKey == 'raw:kanda_poha:13'),
          isFalse);
      expect(state.shoppingItems.any((item) => item.autoKey == 'text:salt to taste'),
          isTrue);
      expect(
        state.shoppingItems
            .firstWhere((item) => item.autoKey == 'text:salt to taste')
            .isChecked,
        isTrue,
      );
      expect(
        state.shoppingItems.firstWhere((item) => item.id == firstItem.id).isChecked,
        isTrue,
      );
      expect(state.shoppingItems.any((item) => item.isManual), isTrue);

      // Clear checked items: only checked items go; unchecked auto items and
      // manual items stay.
      await tester.tap(find.byKey(const Key('shopping_clear_checked_button')));
      await tester.pumpAndSettle();
      expect(state.checkedShoppingCount, 0);
      expect(state.shoppingItems.any((item) => item.isChecked), isFalse);
      expect(
        state.shoppingItems.any((item) => item.autoKey == 'text:salt to taste'),
        isFalse,
      );
      expect(state.shoppingItems.any((item) => item.id == firstItem.id), isFalse);
      final remainingAuto =
          state.shoppingItems.where((item) => !item.isManual).length;
      expect(remainingAuto, greaterThan(0));
      expect(state.shoppingItems.where((item) => item.isManual), hasLength(1));
      expect(
        tester.widget<Text>(find.byKey(const Key('shopping_summary'))).data,
        '${remainingAuto + 1} to buy • 0 checked',
      );

      // Remove the manual item from the list row; auto items remain.
      await _revealAndTapInList(
        tester,
        find.byKey(ValueKey<String>('shopping_remove_${manual.id}')),
        const Key('shopping_list'),
      );
      expect(state.shoppingItems.any((item) => item.isManual), isFalse);
      expect(state.shoppingItems, hasLength(remainingAuto));

      // Clearing the plan and regenerating removes the remaining auto items
      // and brings back the empty state.
      await state.removeMeal(today, MealSlot.lunch);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('shopping_regenerate_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('confirm_regenerate_shopping')));
      await tester.pumpAndSettle();
      expect(state.shoppingItems, isEmpty);
      expect(find.byKey(const Key('shopping_empty_state')), findsOneWidget);
      expect(find.text('Nothing on the list yet'), findsOneWidget);
    });

    testWidgets('an empty shopping list shows guidance and no list',
        (tester) async {
      await _pumpApp(tester);
      await _tapEnsure(tester, find.byKey(const Key('home_quick_shopping')));
      expect(find.byKey(const Key('shopping_empty_state')), findsOneWidget);
      expect(find.byKey(const Key('shopping_list')), findsNothing);
      expect(
        find.text(
          'Add recipes to the meal planner and tap the refresh button to '
          'build a list, or add your own items above.',
        ),
        findsOneWidget,
      );
    });
  });

  group('Heritage screens', () {
    testWidgets('index, regional story and recipe links work offline',
        (tester) async {
      final created = await _pumpApp(tester);
      final state = created.state;
      final regions = state.regions.toList()..sort();
      expect(regions, hasLength(14));

      await _tapEnsure(tester, find.byKey(const Key('home_quick_heritage')));
      expect(find.byKey(const Key('heritage_stories_title')), findsOneWidget);
      expect(find.byKey(const Key('heritage_disclaimer')), findsOneWidget);
      expect(find.text('Stories behind the recipes'), findsOneWidget);

      final firstRegion = regions.first;
      await _revealAndTapInList(
        tester,
        find.byKey(ValueKey<String>('heritage_card_$firstRegion')),
        const Key('heritage_stories_list'),
      );

      final story = state.heritageStoryForRegion(firstRegion)!;
      expect(find.byKey(const Key('heritage_story_scroll')), findsOneWidget);
      expect(
        tester.widget<Text>(find.byKey(const Key('heritage_story_title'))).data,
        story.title,
      );
      expect(find.text(story.lead), findsOneWidget);
      expect(find.byKey(const Key('heritage_disclaimer')), findsOneWidget);
      expect(find.text(story.chapters.first.note), findsOneWidget);

      final firstRecipe = state.recipeById(story.recipeIds.first)!;
      await _revealAndTapInList(
        tester,
        find.byKey(ValueKey<String>('heritage_recipe_${firstRecipe.id}')),
        const Key('heritage_story_scroll'),
      );
      expect(find.byType(RecipeDetailsScreen), findsOneWidget);
      expect(find.text(firstRecipe.name), findsOneWidget);
      expect(find.text(firstRecipe.culturalOrigin), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('heritage_story_scroll')), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('heritage_stories_list')), findsOneWidget);

      // A region near the end of the list can be scrolled to as well.
      final lastRegion = regions.last;
      await _revealInList(
        tester,
        find.byKey(ValueKey<String>('heritage_card_$lastRegion')),
        const Key('heritage_stories_list'),
      );
      expect(
        find.byKey(ValueKey<String>('heritage_card_$lastRegion')),
        findsOneWidget,
      );
    });

    testWidgets('unknown story region shows a friendly empty state',
        (tester) async {
      final created = await _createState();
      await _pumpDirect(
        tester,
        created.state,
        const HeritageStoryDetailScreen(storyRegion: 'Atlantis'),
      );
      expect(find.text('Story not available'), findsOneWidget);
      expect(find.text('Go back'), findsOneWidget);
    });
  });

  group('End-to-end and responsive checks', () {
    testWidgets('plan from details, see it in planner and auto-build shopping',
        (tester) async {
      final created = await _pumpApp(tester);
      final state = created.state;
      final today = MealPlanDate.today();

      await tester.tap(
        find.byKey(const ValueKey<String>('home_featured_masala_dosa')),
      );
      await tester.pumpAndSettle();
      expect(find.byType(RecipeDetailsScreen), findsOneWidget);

      await _tapEnsure(
        tester,
        find.byKey(const Key('details_plan_meal_button')),
      );
      expect(find.byKey(const Key('plan_meal_sheet_title')), findsOneWidget);
      await _tapEnsure(tester, find.byKey(const Key('plan_meal_confirm')));
      expect(find.text('Masala Dosa saved to your meal plan.'), findsOneWidget);
      expect(
        state.mealEntryFor(today, MealSlot.dinner)?.recipeId,
        'masala_dosa',
      );

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('home_greeting')), findsOneWidget);

      await _tapEnsure(tester, find.byKey(const Key('home_quick_planner')));
      expect(find.byKey(const Key('planner_title')), findsOneWidget);
      await _expectPlannerWeekSummary(tester, '1 meal planned this week');
      await _revealInList(
        tester,
        find.byKey(const ValueKey<String>('planner_slot_recipe_dinner')),
        const Key('planner_scroll'),
      );
      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey<String>('planner_slot_recipe_dinner')),
            )
            .data,
        'Masala Dosa',
      );

      expect(state.shoppingItems, isEmpty);
      await _revealAndTapInList(
        tester,
        find.byKey(const Key('planner_shopping_list_button')),
        const Key('planner_scroll'),
      );
      expect(find.byKey(const Key('shopping_title')), findsOneWidget);
      expect(state.shoppingItems, isNotEmpty);
      expect(find.byKey(const Key('shopping_list')), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('planner_title')), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('home_greeting')), findsOneWidget);

      await tester.tap(
        find.byKey(const ValueKey<String>('home_featured_masala_dosa')),
      );
      await tester.pumpAndSettle();
      await _tapEnsure(
        tester,
        find.byKey(const Key('details_start_cooking_button')),
      );
      expect(find.byKey(const Key('cooking_mode_title')), findsOneWidget);
      expect(find.text('Step 1 of 8'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(CookingModeScreen), findsNothing);
    });

    testWidgets('all new screens render on narrow phone in light and dark',
        (tester) async {
      tester.view.physicalSize = const Size(360, 740);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      for (final mode in <ThemeMode>[ThemeMode.light, ThemeMode.dark]) {
        final created = await _createState();
        final state = created.state;
        final today = MealPlanDate.today();
        await state.planMeal(_entry(today, MealSlot.breakfast, 'masala_dosa'));
        await state.setThemeMode(mode);
        await tester.pumpWidget(
          CookivaApp(
            state: state,
            splashDuration: const Duration(milliseconds: 200),
          ),
        );
        await tester.pump(const Duration(milliseconds: 250));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('home_quick_actions')), findsOneWidget);
        expect(tester.takeException(), isNull);

        // Planner with a planned meal.
        await _tapEnsure(tester, find.byKey(const Key('home_quick_planner')));
        expect(find.byKey(const Key('planner_title')), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.pageBack();
        await tester.pumpAndSettle();

        // Shopping list after auto-generation.
        await _tapEnsure(tester, find.byKey(const Key('home_quick_shopping')));
        expect(find.byKey(const Key('shopping_list')), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.pageBack();
        await tester.pumpAndSettle();

        // Heritage stories index.
        await _tapEnsure(tester, find.byKey(const Key('home_quick_heritage')));
        expect(find.byKey(const Key('heritage_stories_title')), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.pageBack();
        await tester.pumpAndSettle();

        // Details with servings control and action row.
        final featured =
            find.byKey(const ValueKey<String>('home_featured_masala_dosa'));
        await _tapEnsure(tester, featured);
        expect(find.text('Heritage & story'), findsOneWidget);
        await _tapEnsure(tester, find.byKey(const Key('servings_increase')));
        expect(find.byKey(const Key('ingredients_scaled_note')), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.pageBack();
        await tester.pumpAndSettle();
      }
    });
  });
}
