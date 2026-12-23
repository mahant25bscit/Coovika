import 'package:cookiva/core/theme/app_theme.dart';
import 'package:cookiva/data/repositories/planner_repository.dart';
import 'package:cookiva/data/repositories/recipe_repository.dart';
import 'package:cookiva/data/sources/sample_categories.dart';
import 'package:cookiva/data/sources/sample_recipes.dart';
import 'package:cookiva/features/recipes/recipe_details_screen.dart';
import 'package:cookiva/models/recipe.dart';
import 'package:cookiva/models/recipe_category.dart';
import 'package:cookiva/services/cookiva_scope.dart';
import 'package:cookiva/services/cookiva_state.dart';
import 'package:cookiva/services/recipe_share_formatter.dart';
import 'package:cookiva/services/recipe_share_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';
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

class _FakeGateway implements RecipeShareGateway {
  ShareResult result = const ShareResult('ok', ShareResultStatus.success);
  bool throwOnShare = false;
  bool throwOnCopy = false;
  String? lastText;
  String? lastSubject;
  Rect? lastOrigin;
  final List<String> copied = <String>[];
  int shareCalls = 0;

  @override
  Future<ShareResult> shareText({
    required String text,
    required String subject,
    Rect? sharePositionOrigin,
  }) async {
    shareCalls++;
    if (throwOnShare) throw StateError('share sheet unavailable');
    lastText = text;
    lastSubject = subject;
    lastOrigin = sharePositionOrigin;
    return result;
  }

  @override
  Future<void> copyText(String text) async {
    if (throwOnCopy) throw StateError('clipboard denied');
    copied.add(text);
  }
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

Future<CookivaState> _pumpDetails(
  WidgetTester tester, {
  required _FakeGateway gateway,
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
        home: RecipeDetailsScreen(
          recipeId: recipeId,
          shareGateway: gateway,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return state;
}

Future<void> _openShareSheet(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('details_share_button')));
  await tester.pumpAndSettle();
  expect(find.byKey(const Key('share_sheet_title')), findsOneWidget);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('RecipeShareFormatter', () {
    final recipe = sampleRecipes.firstWhere((r) => r.id == 'masala_dosa');

    test('formats all recipe content with a labelled sample heritage note',
        () {
      final text = RecipeShareFormatter.format(recipe);

      expect(RecipeShareFormatter.subject(recipe),
          'Masala Dosa — Cookiva recipe');
      expect(text, startsWith('Masala Dosa\n'));
      expect(text, contains('Breakfast • Karnataka • Vegetarian'));
      expect(text, contains(recipe.description));
      expect(text, contains('Prep: 20 min • Cook: 20 min • Serves: 3'));
      expect(text, contains('Ingredients\n-----------'));
      for (final ingredient in recipe.ingredients) {
        expect(text, contains('• $ingredient'));
      }
      expect(text, contains('Method\n------'));
      for (var i = 0; i < recipe.instructions.length; i++) {
        expect(text, contains('${i + 1}. ${recipe.instructions[i]}'));
      }
      expect(text, contains('Cooking tips\n------------'));
      for (final tip in recipe.cookingTips) {
        expect(text, contains('• $tip'));
      }
      expect(
        text,
        contains(
          'Heritage note (illustrative curated sample content): '
          '${recipe.culturalOrigin}',
        ),
      );
      expect(text, contains('Shared from Cookiva'));
    });

    test('labels non-vegetarian recipes and omits empty tips section', () {
      final nonVeg = sampleRecipes.firstWhere((r) => r.id == 'butter_chicken');
      final text = RecipeShareFormatter.format(nonVeg);
      expect(text, contains('Non-vegetarian'));
      expect(text, isNot(contains('Vegetarian •')));

      final withoutTips = recipe.copyWith(cookingTips: const <String>[]);
      final noTipsText = RecipeShareFormatter.format(withoutTips);
      expect(noTipsText, isNot(contains('Cooking tips')));
    });

    test('contains no links, contact details or private data fields', () {
      for (final sample in sampleRecipes) {
        final text = RecipeShareFormatter.format(sample).toLowerCase();
        expect(text, isNot(contains('http://')));
        expect(text, isNot(contains('https://')));
        expect(text, isNot(contains('www.')));
        expect(text, isNot(contains('@')));
        expect(text, isNot(contains('email')));
        expect(text, isNot(contains('password')));
        expect(text, isNot(contains('device id')));
        expect(text, isNot(contains('account')));
      }
    });
  });

  group('Recipe share sheet', () {
    testWidgets('shows a preview and copies the formatted text', (tester) async {
      final gateway = _FakeGateway();
      final state = await _pumpDetails(tester, gateway: gateway);
      final recipe = state.recipeById('masala_dosa')!;
      await _openShareSheet(tester);

      final preview = tester.widget<SelectableText>(
        find.byKey(const Key('share_preview')),
      );
      expect(preview.data, RecipeShareFormatter.format(recipe));
      expect(find.text('Share recipe'), findsOneWidget);
      expect(
        find.textContaining('no personal data is included'),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('copy_recipe_text_button')));
      await tester.pumpAndSettle();

      expect(gateway.copied, <String>[RecipeShareFormatter.format(recipe)]);
      expect(
        find.text('Recipe text copied to clipboard.'),
        findsOneWidget,
      );
    });

    testWidgets('share success sends text and subject then reports shared',
        (tester) async {
      final gateway = _FakeGateway();
      final state = await _pumpDetails(tester, gateway: gateway);
      final recipe = state.recipeById('masala_dosa')!;
      await _openShareSheet(tester);

      await tester.tap(find.byKey(const Key('share_recipe_button')));
      await tester.pumpAndSettle();

      expect(gateway.shareCalls, 1);
      expect(gateway.lastText, RecipeShareFormatter.format(recipe));
      expect(gateway.lastSubject, 'Masala Dosa — Cookiva recipe');
      expect(gateway.copied, isEmpty);
      expect(find.text('Recipe shared.'), findsOneWidget);
    });

    testWidgets('dismissed share sheet reports nothing was shared',
        (tester) async {
      final gateway = _FakeGateway()
        ..result = const ShareResult('', ShareResultStatus.dismissed);
      await _pumpDetails(tester, gateway: gateway);
      await _openShareSheet(tester);

      await tester.tap(find.byKey(const Key('share_recipe_button')));
      await tester.pumpAndSettle();

      expect(find.text('Share sheet closed — nothing was shared.'),
          findsOneWidget);
      expect(gateway.copied, isEmpty);
    });

    testWidgets('unavailable status falls back to copying the text',
        (tester) async {
      final gateway = _FakeGateway()
        ..result = const ShareResult('', ShareResultStatus.unavailable);
      final state = await _pumpDetails(tester, gateway: gateway);
      final recipe = state.recipeById('masala_dosa')!;
      await _openShareSheet(tester);

      await tester.tap(find.byKey(const Key('share_recipe_button')));
      await tester.pumpAndSettle();

      expect(gateway.copied, <String>[RecipeShareFormatter.format(recipe)]);
      expect(
        find.text('Sharing is unavailable right now — recipe text copied instead.'),
        findsOneWidget,
      );
    });

    testWidgets('share errors fall back to copying the text', (tester) async {
      final gateway = _FakeGateway()..throwOnShare = true;
      final state = await _pumpDetails(tester, gateway: gateway);
      final recipe = state.recipeById('masala_dosa')!;
      await _openShareSheet(tester);

      await tester.tap(find.byKey(const Key('share_recipe_button')));
      await tester.pumpAndSettle();

      expect(gateway.copied, <String>[RecipeShareFormatter.format(recipe)]);
      expect(
        find.text('Sharing is unavailable right now — recipe text copied instead.'),
        findsOneWidget,
      );
    });

    testWidgets('copy failure shows a friendly error without crashing',
        (tester) async {
      final gateway = _FakeGateway()..throwOnCopy = true;
      await _pumpDetails(tester, gateway: gateway);
      await _openShareSheet(tester);

      await tester.tap(find.byKey(const Key('copy_recipe_text_button')));
      await tester.pumpAndSettle();

      expect(
        find.text('Could not copy the recipe text. Please try again.'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('sheet can be closed from the close button', (tester) async {
      final gateway = _FakeGateway();
      await _pumpDetails(tester, gateway: gateway);
      await _openShareSheet(tester);

      await tester.tap(find.byKey(const Key('share_sheet_close')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('share_sheet_title')), findsNothing);
      expect(find.text('Masala Dosa'), findsOneWidget);
    });

    testWidgets('dark theme and narrow viewport render the share sheet',
        (tester) async {
      tester.view.physicalSize = const Size(360, 740);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final gateway = _FakeGateway();
      await _pumpDetails(
        tester,
        gateway: gateway,
        themeMode: ThemeMode.dark,
      );
      await _openShareSheet(tester);
      await tester.tap(find.byKey(const Key('share_recipe_button')));
      await tester.pumpAndSettle();

      expect(find.text('Recipe shared.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
