import 'package:cookiva/core/theme/app_theme.dart';
import 'package:cookiva/data/repositories/planner_repository.dart';
import 'package:cookiva/data/repositories/recipe_repository.dart';
import 'package:cookiva/data/sources/sample_categories.dart';
import 'package:cookiva/data/sources/sample_recipes.dart';
import 'package:cookiva/features/cooking/cooking_mode_screen.dart';
import 'package:cookiva/models/recipe.dart';
import 'package:cookiva/models/recipe_category.dart';
import 'package:cookiva/services/cookiva_scope.dart';
import 'package:cookiva/services/cookiva_state.dart';
import 'package:cookiva/services/cooking_timer_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeRecipeRepository implements RecipeRepository {
  final List<Recipe> recipes = List<Recipe>.of(sampleRecipes);

  @override
  Future<void> initialize() async {}

  @override
  Future<List<Recipe>> getRecipes() async => List<Recipe>.of(recipes);

  @override
  Future<List<RecipeCategory>> getCategories() async =>
      List<RecipeCategory>.of(SampleCategories.all);

  @override
  Future<Set<String>> getFavouriteIds() async => <String>{};

  @override
  Future<void> setFavourite(String recipeId, bool isFavourite) async {}

  @override
  Future<void> clearFavourites() async {}
}

Future<CookivaState> _newState() async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  final prefs = await SharedPreferences.getInstance();
  final state = CookivaState(
    recipeRepository: _FakeRecipeRepository(),
    plannerRepository: PreferencesPlannerRepository(preferences: prefs),
  );
  await state.initialize();
  return state;
}

Future<void> _pumpCooking(
  WidgetTester tester, {
  String recipeId = 'masala_dosa',
  ThemeMode themeMode = ThemeMode.light,
}) async {
  final state = await _newState();
  await tester.pumpWidget(
    CookivaScope(
      state: state,
      child: MaterialApp(
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: themeMode,
        home: CookingModeScreen(recipeId: recipeId),
      ),
    ),
  );
  await tester.pump();
}

Future<void> _tapKey(
  WidgetTester tester,
  Key key, {
  bool settle = false,
}) async {
  final finder = find.byKey(key);
  expect(finder, findsOneWidget, reason: 'Missing $key');
  await tester.ensureVisible(finder);
  await tester.pump();
  await tester.tap(finder);
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
  }
}

String _countdown(WidgetTester tester) {
  return tester.widget<Text>(find.byKey(const Key('timer_countdown_text'))).data!;
}

String _status(WidgetTester tester) {
  return tester.widget<Text>(find.byKey(const Key('timer_status_label'))).data!;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('CookingTimerController', () {
    testWidgets('counts down, pauses, resumes, finishes and counts alerts',
        (tester) async {
      final controller = CookingTimerController(
        tickInterval: const Duration(seconds: 1),
      );
      addTearDown(controller.dispose);

      expect(controller.status, CookingTimerStatus.idle);
      expect(controller.hasDuration, isFalse);
      expect(controller.remainingFraction, 0);
      expect(controller.finishCount, 0);

      // Starting without a duration does nothing.
      controller.start();
      expect(controller.isRunning, isFalse);

      controller.start(const Duration(minutes: 1));
      expect(controller.isRunning, isTrue);
      expect(controller.hasDuration, isTrue);
      expect(controller.total, const Duration(minutes: 1));
      expect(controller.formattedRemaining, '01:00');
      expect(controller.remainingFraction, 1.0);

      // Calling start again while running does not reset the elapsed time.
      await tester.pump(const Duration(seconds: 10));
      controller.start();
      expect(controller.remaining, const Duration(seconds: 50));

      await tester.pump(const Duration(seconds: 20));
      expect(controller.remaining, const Duration(seconds: 30));
      expect(controller.formattedRemaining, '00:30');
      expect(controller.remainingFraction, closeTo(0.5, 0.001));

      controller.pause();
      expect(controller.isPaused, isTrue);
      expect(controller.isRunning, isFalse);
      final pausedRemaining = controller.remaining;
      await tester.pump(const Duration(seconds: 10));
      expect(controller.remaining, pausedRemaining);

      controller.resume();
      expect(controller.isRunning, isTrue);
      await tester.pump(const Duration(seconds: 29));
      expect(controller.remaining, const Duration(seconds: 1));
      expect(controller.isFinished, isFalse);

      await tester.pump(const Duration(seconds: 1));
      expect(controller.isFinished, isTrue);
      expect(controller.status, CookingTimerStatus.finished);
      expect(controller.finishCount, 1);
      expect(controller.formattedRemaining, '00:00');
      expect(controller.remainingFraction, 0.0);

      // Start again restarts from the full duration and increments on finish.
      controller.start();
      expect(controller.isRunning, isTrue);
      expect(controller.remaining, const Duration(minutes: 1));
      await tester.pump(const Duration(minutes: 1));
      expect(controller.isFinished, isTrue);
      expect(controller.finishCount, 2);

      controller.reset();
      expect(controller.status, CookingTimerStatus.idle);
      expect(controller.remaining, const Duration(minutes: 1));
      expect(controller.formattedRemaining, '01:00');

      controller.start();
      await tester.pump(const Duration(seconds: 15));
      expect(controller.remaining, const Duration(seconds: 45));
      controller.reset();
      expect(controller.remaining, const Duration(minutes: 1));
      expect(controller.isRunning, isFalse);

      controller.clear();
      expect(controller.hasDuration, isFalse);
      expect(controller.status, CookingTimerStatus.idle);
      expect(controller.remaining, Duration.zero);
      expect(controller.finishCount, 2);
    });

    testWidgets('supports arbitrary durations and notifies listeners',
        (tester) async {
      final controller = CookingTimerController(
        tickInterval: const Duration(seconds: 2),
      );
      addTearDown(controller.dispose);
      var notifications = 0;
      controller.addListener(() => notifications++);

      controller.setDuration(const Duration(minutes: 90));
      expect(controller.hasDuration, isTrue);
      expect(controller.status, CookingTimerStatus.idle);
      expect(controller.formattedRemaining, '1:30:00');
      expect(notifications, 1);

      controller.setDuration(const Duration(minutes: 90));
      expect(notifications, 1, reason: 'No notification when unchanged');

      controller.start();
      expect(notifications, 2);
      await tester.pump(const Duration(seconds: 2));
      expect(controller.remaining, const Duration(minutes: 89, seconds: 58));
      expect(controller.formattedRemaining, '1:29:58');
      expect(notifications, 3);

      // Negative durations are clamped to zero.
      controller.setDuration(const Duration(seconds: -5));
      expect(controller.total, Duration.zero);
      expect(controller.hasDuration, isFalse);

      controller.start(const Duration(minutes: 120));
      await tester.pump(const Duration(seconds: 1));
      expect(controller.isRunning, isTrue);
      controller.pause();
      controller.pause();
      controller.resume();
      controller.resume();
      controller.pause();
      controller.clear();
      expect(controller.isRunning, isFalse);
    });

    test('formats durations as mm:ss or h:mm:ss', () {
      expect(
        CookingTimerController.formatDuration(Duration.zero),
        '00:00',
      );
      expect(
        CookingTimerController.formatDuration(
          const Duration(minutes: 1, seconds: 5),
        ),
        '01:05',
      );
      expect(
        CookingTimerController.formatDuration(
          const Duration(hours: 1, minutes: 2, seconds: 3),
        ),
        '1:02:03',
      );
      expect(
        CookingTimerController.formatDuration(
          const Duration(minutes: 5),
          showHours: true,
        ),
        '0:05:00',
      );
      expect(
        CookingTimerController.formatDuration(const Duration(seconds: -4)),
        '00:00',
      );
    });

    testWidgets('one-shot timers fire once and stop', (tester) async {
      final controller = CookingTimerController(
        tickInterval: const Duration(seconds: 1),
      );
      addTearDown(controller.dispose);
      controller.start(const Duration(seconds: 3));
      await tester.pump(const Duration(seconds: 10));
      expect(controller.finishCount, 1);
      expect(controller.isFinished, isTrue);
      await tester.pump(const Duration(seconds: 10));
      expect(controller.finishCount, 1);
    });
  });

  group('CookingModeScreen', () {
    testWidgets('shows one step at a time with explicit suggested timers',
        (tester) async {
      await _pumpCooking(tester);

      expect(find.byKey(const Key('cooking_mode_title')), findsOneWidget);
      expect(find.byKey(const Key('cooking_title')), findsOneWidget);
      expect(find.text('Masala Dosa'), findsOneWidget);
      expect(find.text('Step 1 of 8'), findsOneWidget);
      expect(find.byKey(const Key('step_timer_suggestion')), findsNothing);
      expect(find.byKey(const Key('timer_suggested_button')), findsNothing);
      expect(find.byKey(const Key('timer_preset_1')), findsOneWidget);
      expect(find.byKey(const Key('timer_preset_3')), findsOneWidget);
      expect(find.byKey(const Key('timer_preset_5')), findsOneWidget);
      expect(find.byKey(const Key('timer_preset_10')), findsOneWidget);
      expect(find.byKey(const Key('timer_custom_button')), findsOneWidget);
      expect(_status(tester), 'No timer running');

      // Previous is disabled on the first step.
      final previous = tester.widget<OutlinedButton>(
        find.byKey(const Key('cooking_prev_button')),
      );
      expect(previous.onPressed, isNull);

      for (var i = 0; i < 4; i++) {
        await _tapKey(tester, const Key('cooking_next_button'));
      }
      expect(find.text('Step 5 of 8'), findsOneWidget);
      expect(find.byKey(const Key('step_timer_suggestion')), findsOneWidget);
      expect(find.text('Suggested timer: 3 min'), findsOneWidget);
      expect(
        find.text('Start suggested timer (3 min)'),
        findsOneWidget,
      );

      // Jump using the step dots to the final step.
      await tester.ensureVisible(find.byKey(const ValueKey<String>('cooking_step_7')));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey<String>('cooking_step_7')));
      await tester.pump();
      expect(find.text('Step 8 of 8'), findsOneWidget);
      expect(find.text('Finish'), findsOneWidget);
    });

    testWidgets('runs the suggested timer, pauses, resumes, resets and alerts',
        (tester) async {
      await _pumpCooking(tester);

      // Go to step 5 (index 4), which has a 3 minute suggested timer.
      for (var i = 0; i < 4; i++) {
        await _tapKey(tester, const Key('cooking_next_button'));
      }
      await _tapKey(tester, const Key('timer_suggested_button'));
      expect(_countdown(tester), '03:00');
      expect(_status(tester), 'Running');
      expect(find.byKey(const Key('timer_pause_button')), findsOneWidget);

      await tester.pump(const Duration(seconds: 1));
      expect(_countdown(tester), '02:59');

      await _tapKey(tester, const Key('timer_pause_button'));
      expect(_status(tester), 'Paused');
      expect(_countdown(tester), '02:59');
      await tester.pump(const Duration(seconds: 5));
      expect(_countdown(tester), '02:59');

      await _tapKey(tester, const Key('timer_resume_button'));
      expect(_status(tester), 'Running');
      await tester.pump(const Duration(seconds: 2));
      expect(_countdown(tester), '02:57');

      await _tapKey(tester, const Key('timer_reset_button'));
      expect(_status(tester), 'No timer running');
      expect(_countdown(tester), '03:00');
      expect(find.byKey(const Key('timer_start_button')), findsOneWidget);

      // Restart and let it finish.
      await _tapKey(tester, const Key('timer_start_button'));
      expect(_status(tester), 'Running');
      await tester.pump(const Duration(minutes: 3));
      await tester.pump();
      expect(_status(tester), "Time's up");
      expect(find.byKey(const Key('timer_finished_panel')), findsOneWidget);
      expect(find.text("Time's up for this step!"), findsOneWidget);
      expect(find.byKey(const Key('cooking_timer_finished_alert')), findsOneWidget);
      expect(find.text('Timer finished — Step 5'), findsOneWidget);

      await _tapKey(tester, const Key('dismiss_timer_alert'));
      expect(find.byKey(const Key('cooking_timer_finished_alert')), findsNothing);
      expect(find.byKey(const Key('timer_finished_panel')), findsOneWidget);

      // Change timer returns to the manual picker.
      await _tapKey(tester, const Key('timer_clear_button'));
      expect(find.byKey(const Key('timer_preset_5')), findsOneWidget);
      expect(find.byKey(const Key('timer_finished_panel')), findsNothing);
    });

    testWidgets('manual presets work and timers are independent per step',
        (tester) async {
      await _pumpCooking(tester);

      // Step 1: start a 1 minute preset timer.
      await _tapKey(tester, const Key('timer_preset_1'));
      expect(_countdown(tester), '01:00');

      // Step 2 has its own idle timer panel.
      await _tapKey(tester, const Key('cooking_next_button'));
      expect(find.text('Step 2 of 8'), findsOneWidget);
      expect(_status(tester), 'No timer running');
      await _tapKey(tester, const Key('timer_preset_5'));
      expect(_countdown(tester), '05:00');

      // Advance 60 seconds: step 1 finishes while step 2 keeps counting.
      await tester.pump(const Duration(seconds: 60));
      await tester.pump();
      expect(find.byKey(const Key('cooking_timer_finished_alert')), findsOneWidget);
      expect(find.text('Timer finished — Step 1'), findsOneWidget);
      expect(_countdown(tester), '04:00');
      expect(_status(tester), 'Running');

      // View the finished step from the alert.
      await _tapKey(tester, const Key('cooking_view_alert_step_button'));
      expect(find.text('Step 1 of 8'), findsOneWidget);
      expect(_countdown(tester), '00:00');
      expect(_status(tester), "Time's up");

      // Step 2 kept its own remaining time.
      await _tapKey(tester, const Key('cooking_next_button'));
      expect(find.text('Step 2 of 8'), findsOneWidget);
      expect(_countdown(tester), '04:00');
      await _tapKey(tester, const Key('timer_pause_button'));
      expect(_status(tester), 'Paused');
      expect(_countdown(tester), '04:00');
    });

    testWidgets('validates and starts a custom timer', (tester) async {
      await _pumpCooking(tester);

      await _tapKey(tester, const Key('timer_custom_button'), settle: true);
      expect(find.text('Custom timer'), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('timer_custom_minutes_field')),
        '0',
      );
      await tester.tap(find.byKey(const Key('timer_custom_start')));
      await tester.pump();
      expect(find.text('Enter a whole number from 1 to 180.'), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('timer_custom_minutes_field')),
        '181',
      );
      await tester.tap(find.byKey(const Key('timer_custom_start')));
      await tester.pump();
      expect(find.text('Enter a whole number from 1 to 180.'), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('timer_custom_minutes_field')),
        'abc',
      );
      await tester.tap(find.byKey(const Key('timer_custom_start')));
      await tester.pump();
      expect(find.text('Enter a whole number from 1 to 180.'), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('timer_custom_minutes_field')),
        '7',
      );
      await tester.tap(find.byKey(const Key('timer_custom_start')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Custom timer'), findsNothing);
      expect(_countdown(tester), '07:00');
      expect(_status(tester), 'Running');

      await tester.pump(const Duration(minutes: 7));
      await tester.pump();
      expect(find.byKey(const Key('cooking_timer_finished_alert')), findsOneWidget);

      // Cancel path leaves the current timer untouched.
      await _tapKey(tester, const Key('timer_clear_button'));
      await _tapKey(tester, const Key('timer_custom_button'), settle: true);
      await tester.tap(find.byKey(const Key('timer_custom_cancel')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('timer_preset_1')), findsOneWidget);
    });

    testWidgets('recipe without timer metadata has no invented suggestions',
        (tester) async {
      await _pumpCooking(tester, recipeId: 'pani_puri');
      final recipe = sampleRecipes.firstWhere((r) => r.id == 'pani_puri');
      expect(recipe.stepTimers, isEmpty);

      for (var i = 0; i < recipe.instructions.length; i++) {
        expect(find.byKey(const Key('step_timer_suggestion')), findsNothing);
        expect(find.byKey(const Key('timer_suggested_button')), findsNothing);
        expect(find.text('Step ${i + 1} of ${recipe.instructions.length}'),
            findsOneWidget);
        if (i < recipe.instructions.length - 1) {
          await _tapKey(tester, const Key('cooking_next_button'));
        }
      }

      // A manual timer is still available on every step.
      await _tapKey(tester, const Key('timer_preset_3'));
      expect(_countdown(tester), '03:00');
      await tester.pump(const Duration(seconds: 5));
      expect(_countdown(tester), '02:55');
      await _tapKey(tester, const Key('timer_pause_button'));
    });

    testWidgets('shows an empty state for an unknown recipe', (tester) async {
      await _pumpCooking(tester, recipeId: 'not_a_recipe');
      expect(find.text('Recipe not found'), findsOneWidget);
      expect(find.text('Go back'), findsOneWidget);
      expect(find.byKey(const Key('cooking_timer_panel')), findsNothing);
    });

    testWidgets('ingredient list expands and shows recipe servings',
        (tester) async {
      await _pumpCooking(tester);
      await tester.ensureVisible(find.byKey(const Key('cooking_ingredients_toggle')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('cooking_ingredients_toggle')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('14 items • serves 3'), findsOneWidget);
      await tester.ensureVisible(find.text('1 cup parboiled rice'));
      expect(find.text('1 cup parboiled rice'), findsOneWidget);
    });

    testWidgets('renders on a narrow phone viewport in dark theme',
        (tester) async {
      tester.view.physicalSize = const Size(360, 740);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await _pumpCooking(tester, themeMode: ThemeMode.dark);
      expect(tester.takeException(), isNull);
      await _tapKey(tester, const Key('timer_preset_1'));
      await tester.pump(const Duration(seconds: 5));
      expect(_countdown(tester), '00:55');
      await _tapKey(tester, const Key('timer_pause_button'));
      await _tapKey(tester, const Key('cooking_next_button'));
      expect(find.text('Step 2 of 8'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
