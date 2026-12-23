import 'package:cookiva/core/utils/ingredient_scaler.dart';
import 'package:cookiva/data/sources/sample_recipes.dart';
import 'package:cookiva/models/ingredient_quantity.dart';
import 'package:flutter_test/flutter_test.dart';

Matcher _quantity({
  required double value,
  required String? unit,
  required String remainder,
  double? rangeEnd,
}) {
  return isA<IngredientQuantity>()
      .having((q) => q.value, 'value', value)
      .having((q) => q.unit, 'unit', unit)
      .having((q) => q.remainder, 'remainder', remainder)
      .having((q) => q.rangeEnd, 'rangeEnd', rangeEnd);
}

void main() {
  group('IngredientParser.parseLeading', () {
    test('parses whole numbers, fractions, mixed numbers and decimals', () {
      expect(
        IngredientParser.parseLeading('2 cups rice'),
        _quantity(value: 2, unit: 'cup', remainder: 'rice'),
      );
      expect(
        IngredientParser.parseLeading('1/2 teaspoon turmeric powder'),
        _quantity(value: 0.5, unit: 'teaspoon', remainder: 'turmeric powder'),
      );
      expect(
        IngredientParser.parseLeading('1 1/2 cups milk'),
        _quantity(value: 1.5, unit: 'cup', remainder: 'milk'),
      );
      expect(
        IngredientParser.parseLeading('0.75 kg potatoes'),
        _quantity(value: 0.75, unit: 'kg', remainder: 'potatoes'),
      );
    });

    test('parses unicode fractions and rejects attached unicode quantities',
        () {
      expect(
        IngredientParser.parseLeading('½ cup yogurt'),
        _quantity(value: 0.5, unit: 'cup', remainder: 'yogurt'),
      );
      expect(
        IngredientParser.parseLeading('1½ tablespoons ghee'),
        isNull,
        reason: 'Only unambiguous leading quantities are parsed.',
      );
    });

    test('parses ranges including both bounds', () {
      final parsed = IngredientParser.parseLeading('10 to 12 curry leaves');
      expect(parsed, isNotNull);
      expect(parsed!.value, 10);
      expect(parsed.rangeEnd, 12);
      expect(parsed.isRange, isTrue);
      expect(parsed.unit, isNull);
      expect(parsed.remainder, 'curry leaves');

      final dashed = IngredientParser.parseLeading('2-3 green chillies');
      expect(dashed?.value, 2);
      expect(dashed?.rangeEnd, 3);
      expect(dashed?.remainder, 'green chillies');
    });

    test('normalises unit aliases and keeps counted items unitless', () {
      expect(IngredientParser.parseLeading('1 tbsp oil')?.unit, 'tablespoon');
      expect(IngredientParser.parseLeading('2 Tbsps oil')?.unit, 'tablespoon');
      expect(IngredientParser.parseLeading('3 tsp salt')?.unit, 'teaspoon');
      expect(IngredientParser.parseLeading('100 grams paneer')?.unit, 'g');
      expect(IngredientParser.parseLeading('2 litres water')?.unit, 'litre');
      expect(IngredientParser.parseLeading('2 onions')?.unit, isNull);
      expect(IngredientParser.parseLeading('4 cloves garlic')?.unit, 'clove');
      expect(IngredientParser.parseLeading('4 cloves')?.unit, isNull);
    });

    test('returns null for text quantities and non-numeric lines', () {
      for (final line in <String>[
        'Salt to taste',
        'A pinch of asafoetida',
        'A few curry leaves',
        'Juice of half a lemon',
        'Chopped coriander for garnish',
        '',
      ]) {
        expect(
          IngredientParser.parseLeading(line),
          isNull,
          reason: '"$line" should not be given a numeric quantity',
        );
      }
    });
  });

  group('IngredientParser.formatQuantity', () {
    test('formats whole numbers, fractions and mixed numbers', () {
      expect(IngredientParser.formatQuantity(2), '2');
      expect(IngredientParser.formatQuantity(0.5), '1/2');
      expect(IngredientParser.formatQuantity(0.25), '1/4');
      expect(IngredientParser.formatQuantity(0.333333), '1/3');
      expect(IngredientParser.formatQuantity(0.666667), '2/3');
      expect(IngredientParser.formatQuantity(1.5), '1 1/2');
      expect(IngredientParser.formatQuantity(2.25), '2 1/4');
      expect(IngredientParser.formatQuantity(1.9999), '2');
    });

    test('trims decimals and rounds large values sensibly', () {
      expect(IngredientParser.formatQuantity(0.7), '0.7');
      expect(IngredientParser.formatQuantity(23.456), '23.5');
      expect(IngredientParser.formatQuantity(120.4), '120');
      expect(IngredientParser.formatQuantity(0), '0');
      expect(IngredientParser.formatQuantity(-1), '-1');
      expect(IngredientParser.formatQuantity(double.nan), 'NaN');
      expect(IngredientParser.formatQuantity(double.infinity), 'Infinity');
    });
  });

  group('IngredientScaler.scaleIngredients', () {
    const lines = <String>[
      '1 cup parboiled rice',
      'Salt to taste',
      '4 medium potatoes, boiled and roughly mashed',
      '1 teaspoon oil or ghee',
      'For the masala: 2 tablespoons oil',
    ];

    test('returns original strings verbatim at the original servings', () {
      final result = IngredientScaler.scaleIngredients(
        lines,
        originalServings: 3,
        targetServings: 3,
      );
      expect(result, lines);
      expect(identical(result, lines), isFalse);
    });

    test('returns original strings verbatim for invalid serving counts', () {
      final result = IngredientScaler.scaleIngredients(
        lines,
        originalServings: 0,
        targetServings: 4,
      );
      expect(result, lines);
    });

    test('scales numeric lines and leaves text quantities untouched', () {
      final result = IngredientScaler.scaleIngredients(
        <String>[
          '1 cup parboiled rice',
          '1/2 teaspoon turmeric powder',
          '2 green chillies, slit',
          'Salt to taste',
          'A pinch of asafoetida',
          'Juice of half a lemon',
          'A few curry leaves',
        ],
        originalServings: 2,
        targetServings: 4,
      );

      expect(result, <String>[
        '2 cups parboiled rice',
        '1 teaspoon turmeric powder',
        '4 green chillies, slit',
        'Salt to taste',
        'A pinch of asafoetida',
        'Juice of half a lemon',
        'A few curry leaves',
      ]);
    });

    test('scales fractions, mixed numbers, unicode fractions and ranges', () {
      final result = IngredientScaler.scaleIngredients(
        <String>[
          '1/3 cup split black gram (urad dal)',
          '1 1/2 cups milk',
          '½ cup yogurt',
          '10 to 12 curry leaves',
          '2-3 green chillies',
        ],
        originalServings: 2,
        targetServings: 6,
      );

      expect(result, <String>[
        '1 cup split black gram (urad dal)',
        '4 1/2 cups milk',
        '1 1/2 cups yogurt',
        '30 to 36 curry leaves',
        '6 to 9 green chillies',
      ]);
    });

    test('pluralises countable nouns when scaling up from one', () {
      final result = IngredientScaler.scaleIngredients(
        <String>[
          '1 small onion, quartered',
          '1 tomato, chopped',
          '1 small lemon-sized ball of tamarind',
          '1 bay leaf',
          '1 bunch spinach',
        ],
        originalServings: 2,
        targetServings: 4,
      );

      expect(result, <String>[
        '2 small onions, quartered',
        '2 tomatoes, chopped',
        '2 small lemon-sized balls of tamarind',
        '2 bay leaves',
        '2 bunches spinach',
      ]);
    });

    test('scales compound and prefixed segments independently', () {
      expect(
        IngredientScaler.scaleLine('1 teaspoon oil or ghee', 2),
        '2 teaspoons oil or ghee',
      );
      expect(
        IngredientScaler.scaleLine('For the masala: 2 tablespoons oil', 2),
        'For the masala: 4 tablespoons oil',
      );
      expect(
        IngredientScaler.scaleLine(
          '1 cup milk and 2 tablespoons sugar',
          0.5,
        ),
        '1/2 cup milk and 1 tablespoon sugar',
      );
      expect(
        IngredientScaler.scaleLine('Salt and pepper to taste', 2),
        'Salt and pepper to taste',
      );
    });

    test('scales down to smaller servings with friendly measures', () {
      expect(
        IngredientScaler.scaleLine('2 cups thick poha', 0.5),
        '1 cup thick poha',
      );
      expect(
        IngredientScaler.scaleLine('1 cup parboiled rice', 1 / 3),
        '1/3 cup parboiled rice',
      );
      expect(
        IngredientScaler.scaleLine('2 tablespoons chopped coriander', 0.25),
        '1/2 tablespoon chopped coriander',
      );
    });

    test('keeps serving bounds at 1 and 12', () {
      expect(IngredientScaler.minServings, 1);
      expect(IngredientScaler.maxServings, 12);
    });
  });

  group('Sample catalogue scaling safety', () {
    test('every sample recipe scales without throwing and preserves text',
        () {
      final numericLeading = RegExp(r'^\s*(?:\d|[\u00BC-\u00BE\u2150-\u215E])');
      final anyNumber = RegExp(r'[\d\u00BC-\u00BE\u2150-\u215E]');

      for (final recipe in sampleRecipes) {
        final doubled = IngredientScaler.scaleIngredients(
          recipe.ingredients,
          originalServings: recipe.servings,
          targetServings: recipe.servings * 2,
        );
        expect(doubled, hasLength(recipe.ingredients.length));

        final halved = IngredientScaler.scaleIngredients(
          recipe.ingredients,
          originalServings: recipe.servings,
          targetServings: 1,
        );
        expect(halved, hasLength(recipe.ingredients.length));

        for (var i = 0; i < recipe.ingredients.length; i++) {
          final original = recipe.ingredients[i];
          if (!numericLeading.hasMatch(original) &&
              !anyNumber.hasMatch(original)) {
            // Pure text quantities (no numeric part anywhere, not even after
            // a `For the ...:` prefix) must never gain invented numbers.
            expect(
              doubled[i],
              original,
              reason: '${recipe.id}: "$original" should stay untouched',
            );
            expect(
              halved[i],
              original,
              reason: '${recipe.id}: "$original" should stay untouched',
            );
          }
        }
      }
    });

    test('timer metadata only references real steps with positive minutes',
        () {
      expect(sampleRecipes, hasLength(27));
      var recipesWithTimers = 0;
      for (final recipe in sampleRecipes) {
        if (recipe.stepTimers.isNotEmpty) recipesWithTimers++;
        for (final entry in recipe.stepTimers.entries) {
          expect(
            entry.key,
            inInclusiveRange(0, recipe.instructions.length - 1),
            reason: '${recipe.id} has a timer for a missing step',
          );
          expect(
            recipe.timerMinutesForStep(entry.key),
            greaterThan(0),
            reason: '${recipe.id} has a non-positive timer',
          );
        }
      }
      expect(recipesWithTimers, 26);
      expect(sampleRecipes.firstWhere((r) => r.id == 'pani_puri').stepTimers,
          isEmpty);
      expect(
        sampleRecipes.firstWhere((r) => r.id == 'masala_dosa')
            .timerMinutesForStep(4),
        3,
      );
    });
  });
}
