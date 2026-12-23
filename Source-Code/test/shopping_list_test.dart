import 'package:cookiva/core/utils/shopping_list_generator.dart';
import 'package:cookiva/data/sources/sample_recipes.dart';
import 'package:cookiva/models/meal_plan.dart';
import 'package:cookiva/models/recipe.dart';
import 'package:cookiva/models/shopping_item.dart';
import 'package:flutter_test/flutter_test.dart';

Recipe _recipe(String id, List<String> ingredients) {
  return Recipe(
    id: id,
    name: 'Recipe $id',
    description: 'Test recipe',
    image: 'assets/images/recipes/masala_dosa.png',
    category: 'breakfast',
    region: 'Test Region',
    culturalOrigin: 'Test origin',
    preparationTime: 5,
    cookingTime: 10,
    servings: 2,
    ingredients: ingredients,
    instructions: const <String>['Cook it.'],
    cookingTips: const <String>[],
    isVegetarian: true,
    isFeatured: false,
    isPopular: false,
    createdAt: DateTime.utc(2026, 1, 1),
  );
}

MealPlanEntry _entry(DateTime date, MealSlot slot, String recipeId) {
  return MealPlanEntry(date: date, slot: slot, recipeId: recipeId);
}

ShoppingItem? _byKey(List<ShoppingItem> items, String autoKey) {
  for (final item in items) {
    if (item.autoKey == autoKey) return item;
  }
  return null;
}

void main() {
  group('ShoppingListGenerator.generate', () {
    final recipes = <String, Recipe>{
      'r1': _recipe('r1', <String>[
        '1 cup milk',
        '1 tbsp oil',
        'Salt to taste',
        'Oil or ghee for cooking',
        '1 cup milk plus more',
        '1 tbsp oil',
      ]),
      'r2': _recipe('r2', <String>[
        '1/2 cup milk',
        '2 tablespoons oil',
        'Salt to taste',
        'For the batter: 1 cup rice',
        '1 cup rice',
      ]),
    };
    Recipe? lookup(String id) => recipes[id];

    List<ShoppingItem> generateBasic() {
      return ShoppingListGenerator.generate(
        entries: <MealPlanEntry>[
          _entry(DateTime(2026, 12, 14), MealSlot.lunch, 'r1'),
          _entry(DateTime(2026, 12, 15), MealSlot.dinner, 'r1'),
          _entry(DateTime(2026, 12, 16), MealSlot.breakfast, 'r2'),
        ],
        recipeById: lookup,
      );
    }

    test('combines safe numeric items by canonical unit and name', () {
      final items = generateBasic();

      final milk = _byKey(items, 'count:cup:milk');
      expect(milk, isNotNull);
      expect(milk!.id, 'auto:count:cup:milk');
      expect(milk.text, '2 1/2 cups milk');
      expect(milk.category, ShoppingCategory.dairy);
      expect(milk.source, ShoppingItemSource.planned);

      final oil = _byKey(items, 'count:tablespoon:oil');
      expect(oil, isNotNull);
      // r1 lists oil twice per meal (2 meals = 4 tbsp) and r2 adds 2 tbsp.
      expect(oil!.text, '6 tablespoons oil');
      expect(oil.category, ShoppingCategory.oilsAndCondiments);

      final rice = _byKey(items, 'count:cup:rice');
      expect(rice, isNotNull);
      expect(rice!.text, '1 cup rice');
      expect(rice.category, ShoppingCategory.grainsAndPulses);
    });

    test('counts every meal occurrence, including repeated recipes', () {
      final items = ShoppingListGenerator.generate(
        entries: <MealPlanEntry>[
          _entry(DateTime(2026, 12, 14), MealSlot.lunch, 'r1'),
          _entry(DateTime(2026, 12, 15), MealSlot.lunch, 'r1'),
        ],
        recipeById: lookup,
      );

      expect(_byKey(items, 'count:cup:milk')!.text, '2 cups milk');
      // r1 lists 1 tbsp oil twice, so two planned meals make 4 tbsp.
      expect(_byKey(items, 'count:tablespoon:oil')!.text, '4 tablespoons oil');
      expect(_byKey(items, 'text:salt to taste')!.text, 'Salt to taste × 2');
      expect(
        _byKey(items, 'raw:r1:3')!.text,
        'Oil or ghee for cooking × 2',
      );
      expect(
        _byKey(items, 'raw:r1:4')!.text,
        '1 cup milk plus more × 2',
      );
    });

    test('groups identical unparseable text lines with a multiplier', () {
      final items = generateBasic();

      final salt = _byKey(items, 'text:salt to taste');
      expect(salt, isNotNull);
      expect(salt!.text, 'Salt to taste × 3');
      expect(salt.category, ShoppingCategory.spices);
      expect(salt.id, 'auto:text:salt to taste');
    });

    test('keeps compound and prefixed lines separate per recipe', () {
      final items = generateBasic();

      final oilOrGhee = _byKey(items, 'raw:r1:3');
      expect(oilOrGhee, isNotNull);
      expect(oilOrGhee!.text, 'Oil or ghee for cooking × 2');
      expect(oilOrGhee.category, ShoppingCategory.oilsAndCondiments);

      final plusMore = _byKey(items, 'raw:r1:4');
      expect(plusMore, isNotNull);
      expect(plusMore!.text, '1 cup milk plus more × 2');
      expect(plusMore.category, ShoppingCategory.dairy);

      final prefixed = _byKey(items, 'raw:r2:3');
      expect(prefixed, isNotNull);
      expect(prefixed!.text, 'For the batter: 1 cup rice');
      expect(prefixed.category, ShoppingCategory.grainsAndPulses);
    });

    test('keeps unparseable lines without numeric parts as text', () {
      final items = ShoppingListGenerator.generate(
        entries: <MealPlanEntry>[
          _entry(DateTime(2026, 12, 14), MealSlot.lunch, 'r1'),
        ],
        recipeById: (id) => _recipe(id, <String>[
          'A pinch of asafoetida',
          'A few curry leaves',
          'Juice of half a lemon',
          'Chopped coriander for garnish',
        ]),
      );

      expect(items, hasLength(4));
      expect(_byKey(items, 'text:a pinch of asafoetida')!.text,
          'A pinch of asafoetida');
      expect(items.every((item) => item.autoKey!.startsWith('text:')), isTrue);
    });

    test('supports ranges and canonical unit aliases', () {
      final items = ShoppingListGenerator.generate(
        entries: <MealPlanEntry>[
          _entry(DateTime(2026, 12, 14), MealSlot.lunch, 'r1'),
          _entry(DateTime(2026, 12, 15), MealSlot.dinner, 'r1'),
        ],
        recipeById: (id) => _recipe(id, <String>[
          '10 to 12 curry leaves',
          '1 tbsp ghee',
          '2 tablespoons ghee',
          '1 tsp cumin seeds',
          '1 teaspoon cumin seeds',
        ]),
      );

      expect(
        _byKey(items, 'count:count:curry leaf')!.text,
        '20 to 24 curry leaves',
      );
      // Planned twice: (1 tbsp + 2 tbsp) × 2 = 6 tablespoons.
      expect(_byKey(items, 'count:tablespoon:ghee')!.text, '6 tablespoons ghee');
      expect(
        _byKey(items, 'count:teaspoon:cumin seed')!.text,
        '4 teaspoons cumin seeds',
      );
    });

    test('does not combine different canonical units or different names', () {
      final items = ShoppingListGenerator.generate(
        entries: <MealPlanEntry>[
          _entry(DateTime(2026, 12, 14), MealSlot.lunch, 'r1'),
        ],
        recipeById: (id) => _recipe(id, <String>[
          '1 cup rice',
          '100 g rice',
          '1 cup basmati rice',
        ]),
      );

      expect(items, hasLength(3));
      expect(_byKey(items, 'count:cup:rice')!.text, '1 cup rice');
      expect(_byKey(items, 'count:g:rice')!.text, '100 g rice');
      expect(_byKey(items, 'count:cup:basmati rice')!.text,
          '1 cup basmati rice');
    });

    test('pluralises counts and keeps unit names grammatical', () {
      final items = ShoppingListGenerator.generate(
        entries: <MealPlanEntry>[
          _entry(DateTime(2026, 12, 14), MealSlot.lunch, 'r1'),
        ],
        recipeById: (id) => _recipe(id, <String>[
          '2 onions',
          '1 tomato',
          '1/2 cup green peas',
          '1 bunch spinach',
        ]),
      );

      expect(_byKey(items, 'count:count:onion')!.text, '2 onions');
      expect(_byKey(items, 'count:count:tomato')!.text, '1 tomato');
      expect(_byKey(items, 'count:cup:green pea')!.text, '1/2 cup green peas');
      expect(_byKey(items, 'count:bunch:spinach')!.text, '1 bunch spinach');
    });

    test('ignores entries for unknown recipes and preserves deterministic ids',
        () {
      final entries = <MealPlanEntry>[
        _entry(DateTime(2026, 12, 14), MealSlot.lunch, 'ghost'),
        _entry(DateTime(2026, 12, 14), MealSlot.dinner, 'r1'),
      ];
      final first = ShoppingListGenerator.generate(
        entries: entries,
        recipeById: lookup,
      );
      final second = ShoppingListGenerator.generate(
        entries: entries,
        recipeById: lookup,
      );

      expect(first, equals(second));
      for (final item in first) {
        expect(item.id, 'auto:${item.autoKey}');
        expect(item.autoKey, isNotEmpty);
        expect(item.source, ShoppingItemSource.planned);
      }
    });

    test('orders items by shopping category', () {
      final items = generateBasic();
      final indices =
          items.map((item) => item.category.index).toList(growable: false);
      final sorted = List<int>.of(indices)..sort();
      expect(indices, sorted);
    });

    test('returns an empty list when there are no planned meals', () {
      expect(
        ShoppingListGenerator.generate(
          entries: const <MealPlanEntry>[],
          recipeById: lookup,
        ),
        isEmpty,
      );
    });

    test('deduplicates identical lines inside one recipe', () {
      final items = ShoppingListGenerator.generate(
        entries: <MealPlanEntry>[
          _entry(DateTime(2026, 12, 14), MealSlot.lunch, 'r1'),
        ],
        recipeById: (id) => _recipe(id, <String>[
          '1 tbsp oil',
          '1 tbsp oil',
          'Salt to taste',
          'Salt to taste',
        ]),
      );

      expect(_byKey(items, 'count:tablespoon:oil')!.text, '2 tablespoons oil');
      expect(_byKey(items, 'text:salt to taste')!.text, 'Salt to taste × 2');
    });
  });

  group('ShoppingListGenerator.merge', () {
    test('keeps manual items, preserves checked auto items and drops removed',
        () {
      const existing = <ShoppingItem>[
        ShoppingItem(
          id: 'manual:1',
          text: 'Mangoes',
          category: ShoppingCategory.fruits,
          source: ShoppingItemSource.manual,
          createdAt: 9,
        ),
        ShoppingItem(
          id: 'auto:count:cup:milk',
          text: '1 cup milk',
          category: ShoppingCategory.dairy,
          source: ShoppingItemSource.planned,
          autoKey: 'count:cup:milk',
          isChecked: true,
          createdAt: 5,
        ),
        ShoppingItem(
          id: 'auto:count:cup:sugar',
          text: '1 cup sugar',
          category: ShoppingCategory.oilsAndCondiments,
          source: ShoppingItemSource.planned,
          autoKey: 'count:cup:sugar',
          isChecked: true,
          createdAt: 2,
        ),
        ShoppingItem(
          id: 'manual:2',
          text: 'Batteries',
          category: ShoppingCategory.other,
          source: ShoppingItemSource.manual,
          isChecked: true,
          createdAt: 4,
        ),
      ];
      const generated = <ShoppingItem>[
        ShoppingItem(
          id: 'auto:count:cup:milk',
          text: '2 cups milk',
          category: ShoppingCategory.dairy,
          source: ShoppingItemSource.planned,
          autoKey: 'count:cup:milk',
          createdAt: 0,
        ),
        ShoppingItem(
          id: 'auto:count:count:bread',
          text: '2 bread',
          category: ShoppingCategory.grainsAndPulses,
          source: ShoppingItemSource.planned,
          autoKey: 'count:count:bread',
          createdAt: 1,
        ),
      ];

      final merged = ShoppingListGenerator.merge(
        existing: existing,
        generated: generated,
      );

      expect(merged, hasLength(4));
      expect(merged.any((item) => item.autoKey == 'count:cup:sugar'), isFalse);

      final milk = merged.firstWhere((item) => item.id == 'auto:count:cup:milk');
      expect(milk.text, '2 cups milk');
      expect(milk.isChecked, isTrue);
      expect(milk.createdAt, 5);

      final bread =
          merged.firstWhere((item) => item.autoKey == 'count:count:bread');
      expect(bread.isChecked, isFalse);
      expect(bread.createdAt, 10);

      final manuals = merged.where((item) => item.isManual).toList();
      expect(manuals.map((item) => item.id), <String>['manual:1', 'manual:2']);
      expect(manuals.last.isChecked, isTrue);
    });

    test('removes all auto items when regenerated from an empty plan', () {
      const existing = <ShoppingItem>[
        ShoppingItem(
          id: 'auto:count:cup:milk',
          text: '1 cup milk',
          category: ShoppingCategory.dairy,
          source: ShoppingItemSource.planned,
          autoKey: 'count:cup:milk',
          isChecked: true,
        ),
        ShoppingItem(
          id: 'manual:1',
          text: 'Mangoes',
          category: ShoppingCategory.fruits,
          source: ShoppingItemSource.manual,
        ),
      ];

      final merged = ShoppingListGenerator.merge(
        existing: existing,
        generated: const <ShoppingItem>[],
      );

      expect(merged, hasLength(1));
      expect(merged.single.id, 'manual:1');
    });
  });

  group('ShoppingListGenerator.categorize', () {
    test('classifies common ingredient lines into shop aisles', () {
      expect(ShoppingListGenerator.categorize('200 g paneer'),
          ShoppingCategory.dairy);
      expect(ShoppingListGenerator.categorize('1 cup coconut milk'),
          ShoppingCategory.dairy);
      expect(ShoppingListGenerator.categorize('2 eggs'),
          ShoppingCategory.dairy);
      expect(ShoppingListGenerator.categorize('500 g chicken'),
          ShoppingCategory.meatAndFish);
      expect(ShoppingListGenerator.categorize('1 kg rohu fish'),
          ShoppingCategory.meatAndFish);
      expect(ShoppingListGenerator.categorize('2 onions'),
          ShoppingCategory.produce);
      expect(ShoppingListGenerator.categorize('1 bulb garlic'),
          ShoppingCategory.produce);
      expect(ShoppingListGenerator.categorize('1 cup rice'),
          ShoppingCategory.grainsAndPulses);
      expect(ShoppingListGenerator.categorize('1 cup besan'),
          ShoppingCategory.grainsAndPulses);
      expect(ShoppingListGenerator.categorize('1/2 teaspoon turmeric powder'),
          ShoppingCategory.spices);
      expect(ShoppingListGenerator.categorize('2 tablespoons oil'),
          ShoppingCategory.oilsAndCondiments);
      expect(ShoppingListGenerator.categorize('1 lemon'),
          ShoppingCategory.fruits);
      expect(ShoppingListGenerator.categorize('1 cup baking soda'),
          ShoppingCategory.other);
      expect(ShoppingListGenerator.categorize('Aluminium foil'),
          ShoppingCategory.other);
    });
  });

  group('Sample catalogue shopping safety', () {
    test('keeps ambiguous sample lines separate and ids stable', () {
      final lookup = <String, Recipe>{
        for (final recipe in sampleRecipes) recipe.id: recipe,
      };
      final entries = <MealPlanEntry>[
        _entry(DateTime(2026, 12, 14), MealSlot.breakfast, 'masala_dosa'),
        _entry(DateTime(2026, 12, 14), MealSlot.lunch, 'idli_sambar'),
        _entry(DateTime(2026, 12, 14), MealSlot.dinner, 'kanda_poha'),
      ];
      final items = ShoppingListGenerator.generate(
        entries: entries,
        recipeById: (id) => lookup[id],
      );

      final ids = items.map((item) => item.id).toList();
      expect(ids.toSet(), hasLength(ids.length));

      // Identical text lines combine across recipes.
      expect(_byKey(items, 'text:salt to taste')!.text, 'Salt to taste × 3');
      expect(
        _byKey(items, 'text:a few curry leaves')!.text,
        'A few curry leaves × 2',
      );

      // Ambiguous oil lines stay as separate raw items, not merged.
      expect(_byKey(items, 'raw:masala_dosa:5')!.text,
          'Oil or ghee for cooking');
      expect(_byKey(items, 'raw:idli_sambar:13')!.text, '1 teaspoon oil or ghee');
      expect(
        _byKey(items, 'raw:masala_dosa:5')!.text,
        isNot(equals(_byKey(items, 'raw:idli_sambar:13')!.text)),
      );

      // Compound sample lines are kept raw instead of numerically combined.
      for (final item in items.where(
        (item) => item.autoKey!.startsWith('count:'),
      )) {
        expect(item.text, isNot(matches(RegExp(r'\b(?:or|plus)\b'))));
        expect(item.text.contains(':'), isFalse);
      }

      // Same recipe planned on two days doubles its quantities.
      final repeated = ShoppingListGenerator.generate(
        entries: <MealPlanEntry>[
          _entry(DateTime(2026, 12, 14), MealSlot.lunch, 'masala_dosa'),
          _entry(DateTime(2026, 12, 15), MealSlot.lunch, 'masala_dosa'),
        ],
        recipeById: (id) => lookup[id],
      );
      expect(_byKey(repeated, 'count:cup:parboiled rice')!.text,
          '2 cups parboiled rice');
      expect(_byKey(repeated, 'text:salt to taste')!.text,
          'Salt to taste × 2');
    });
  });
}
