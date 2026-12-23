import '../../models/meal_plan.dart';
import '../../models/recipe.dart';
import '../../models/shopping_item.dart';
import 'ingredient_scaler.dart';

/// Builds and refreshes the offline shopping list from planned meals.
///
/// The generator is deliberately conservative because Cookiva's ingredient
/// lines are written for people, not as structured data:
///
/// * Lines with one clear numeric quantity and a simple ingredient name are
///   combined when they share the same canonical unit and normalised name.
/// * Lines that are identical text (`Salt to taste`) are grouped and shown
///   with `× N`.
/// * Compound or ambiguous lines (`oil or ghee`, `... plus more`, lines with
///   a `For the ...:` prefix) stay separate per recipe so nothing is
///   incorrectly merged or scaled.
abstract final class ShoppingListGenerator {
  /// Generates fresh auto items from [entries], counting each planned meal
  /// occurrence (the same recipe planned on two days counts twice).
  static List<ShoppingItem> generate({
    required List<MealPlanEntry> entries,
    required Recipe? Function(String recipeId) recipeById,
  }) {
    final occurrences = <String, int>{};
    final recipeOrder = <String>[];
    for (final entry in entries) {
      if (recipeById(entry.recipeId) == null) continue;
      if (!occurrences.containsKey(entry.recipeId)) {
        recipeOrder.add(entry.recipeId);
      }
      occurrences[entry.recipeId] = (occurrences[entry.recipeId] ?? 0) + 1;
    }

    final numeric = <String, _NumericAccumulator>{};
    final text = <String, _TextAccumulator>{};
    final raw = <String, _TextAccumulator>{};

    for (final recipeId in recipeOrder) {
      final recipe = recipeById(recipeId)!;
      final count = occurrences[recipeId]!;
      for (var i = 0; i < recipe.ingredients.length; i++) {
        final line = recipe.ingredients[i].trim().replaceAll(
              RegExp(r'\s+'),
              ' ',
            );
        if (line.isEmpty) continue;
        final parsed = _parseSimple(line);
        if (parsed != null) {
          final key =
              'count:${parsed.unit ?? 'count'}:${parsed.singularName}';
          final accumulator = numeric.putIfAbsent(
            key,
            () => _NumericAccumulator(
              unit: parsed.unit,
              singularName: parsed.singularName,
              pluralName: parsed.pluralName,
              category: parsed.category,
              preferPlural: parsed.preferPlural,
            ),
          );
          accumulator.add(parsed, count);
        } else if (_isCompound(line)) {
          final key = 'raw:$recipeId:$i';
          final accumulator = raw.putIfAbsent(
            key,
            () => _TextAccumulator(line, categorize(line)),
          );
          accumulator.count += count;
        } else {
          final key = 'text:${_normalizeText(line)}';
          final accumulator = text.putIfAbsent(
            key,
            () => _TextAccumulator(line, categorize(line)),
          );
          accumulator.count += count;
        }
      }
    }

    final drafts = <_ItemDraft>[];
    var sequence = 0;
    numeric.forEach((key, accumulator) {
      drafts.add(
        _ItemDraft(
          autoKey: key,
          text: accumulator.displayText,
          category: accumulator.category,
          sequence: sequence++,
        ),
      );
    });
    text.forEach((key, accumulator) {
      drafts.add(
        _ItemDraft(
          autoKey: key,
          text: accumulator.displayText,
          category: accumulator.category,
          sequence: sequence++,
        ),
      );
    });
    raw.forEach((key, accumulator) {
      drafts.add(
        _ItemDraft(
          autoKey: key,
          text: accumulator.displayText,
          category: accumulator.category,
          sequence: sequence++,
        ),
      );
    });

    // Group visually by shop aisle while keeping a deterministic order.
    drafts.sort((a, b) {
      final byCategory = a.category.index.compareTo(b.category.index);
      if (byCategory != 0) return byCategory;
      return a.sequence.compareTo(b.sequence);
    });

    return <ShoppingItem>[
      for (var i = 0; i < drafts.length; i++)
        ShoppingItem(
          id: 'auto:${drafts[i].autoKey}',
          text: drafts[i].text,
          category: drafts[i].category,
          source: ShoppingItemSource.planned,
          autoKey: drafts[i].autoKey,
          createdAt: i,
        ),
    ];
  }

  /// Merges freshly [generated] auto items into an [existing] list.
  ///
  /// Manual items are always preserved untouched. Auto items that still exist
  /// keep their checked state (matched by stable [ShoppingItem.autoKey]); auto
  /// items that are no longer produced by the meal plan are removed.
  static List<ShoppingItem> merge({
    required List<ShoppingItem> existing,
    required List<ShoppingItem> generated,
  }) {
    final previousAuto = <String, ShoppingItem>{};
    final manual = <ShoppingItem>[];
    for (final item in existing) {
      if (item.isManual) {
        manual.add(item);
      } else if (item.autoKey != null) {
        previousAuto[item.autoKey!] = item;
      }
    }

    var nextCreatedAt = 0;
    for (final item in <ShoppingItem>[...existing, ...generated]) {
      if (item.createdAt >= nextCreatedAt) {
        nextCreatedAt = item.createdAt + 1;
      }
    }

    final merged = <ShoppingItem>[];
    for (final item in generated) {
      final previous = previousAuto[item.autoKey];
      if (previous != null) {
        merged.add(
          item.copyWith(
            isChecked: previous.isChecked,
            createdAt: previous.createdAt,
          ),
        );
      } else {
        merged.add(item.copyWith(createdAt: nextCreatedAt++));
      }
    }
    merged.addAll(manual);
    return merged;
  }

  /// Classifies a shopping line into one shop aisle.
  ///
  /// Priority follows the rules documented on the generator: fish & meat,
  /// dairy & eggs, oils & condiments, spices, grains & pulses, fruits,
  /// vegetables & herbs, then pantry & other. `garlic` is always a vegetable
  /// and `coconut milk` is always dairy.
  static ShoppingCategory categorize(String text) {
    final t = text.toLowerCase();
    bool has(String word) => RegExp(
          '(^|[^a-z])${RegExp.escape(word)}([^a-z]|\$)',
        ).hasMatch(t);

    bool hasAny(List<String> words) => words.any(has);

    if (hasAny(const <String>['baking soda', 'baking powder'])) {
      return ShoppingCategory.other;
    }

    if (hasAny(const <String>[
      'fish',
      'chicken',
      'lamb',
      'mutton',
      'prawn',
      'shrimp',
      'meat',
      'rohu',
      'kingfish',
      'pomfret',
      'keema',
      'mince',
      'crab',
    ])) {
      return ShoppingCategory.meatAndFish;
    }

    if (hasAny(const <String>[
      'milk',
      'paneer',
      'yogurt',
      'curd',
      'cream',
      'butter',
      'khoya',
      'mawa',
      'buttermilk',
      'cheese',
      'egg',
      'eggs',
      'malai',
    ])) {
      return ShoppingCategory.dairy;
    }

    if (hasAny(const <String>[
      'oil',
      'ghee',
      'vinegar',
      'tamarind',
      'jaggery',
      'sugar',
      'honey',
      'sauce',
      'ketchup',
      'condiment',
    ])) {
      return ShoppingCategory.oilsAndCondiments;
    }

    if (hasAny(const <String>[
      'salt',
      'asafoetida',
      'hing',
      'cumin',
      'turmeric',
      'garam masala',
      'chole masala',
      'sambar powder',
      'rasam powder',
      'bisi bele bath powder',
      'coriander seed',
      'coriander seeds',
      'coriander powder',
      'chilli powder',
      'red chilli',
      'red chillies',
      'cardamom',
      'cinnamon',
      'clove',
      'bay leaf',
      'bay leaves',
      'pepper',
      'peppercorn',
      'mustard seed',
      'mustard seeds',
      'fenugreek',
      'sesame',
      'ajwain',
      'carom',
      'amchur',
      'mango powder',
      'kalonji',
      'nigella',
      'panch phoron',
      'kasuri methi',
      'saffron',
      'fennel',
      'ginger powder',
      'spice',
      'seasoning',
      'masala',
      'powder',
    ])) {
      return ShoppingCategory.spices;
    }

    if (hasAny(const <String>[
      'rice',
      'flour',
      'dal',
      'lentil',
      'lentils',
      'gram',
      'besan',
      'semolina',
      'sooji',
      'rava',
      'poha',
      'vermicelli',
      'semiya',
      'chickpea',
      'chickpeas',
      'chana',
      'rajma',
      'kidney bean',
      'kidney beans',
      'moong',
      'urad',
      'toor',
      'pigeon pea',
      'sattu',
      'maize',
      'cornmeal',
      'oats',
      'wheat',
      'puri',
      'papad',
      'baati',
      'millet',
      'bread',
    ])) {
      return ShoppingCategory.grainsAndPulses;
    }

    if (hasAny(const <String>[
      'lemon',
      'lemons',
      'lime',
      'limes',
      'mango',
      'mangoes',
      'banana',
      'bananas',
      'apple',
      'apples',
      'orange',
      'oranges',
      'coconut',
      'coconuts',
      'fruit',
      'fruits',
      'pomegranate',
      'pomegranates',
      'guava',
      'guavas',
      'papaya',
      'papayas',
    ])) {
      return ShoppingCategory.fruits;
    }

    if (hasAny(const <String>[
      'onion',
      'onions',
      'shallot',
      'shallots',
      'tomato',
      'tomatoes',
      'potato',
      'potatoes',
      'chilli',
      'chillies',
      'ginger',
      'garlic',
      'curry leaf',
      'curry leaves',
      'coriander',
      'mint',
      'spinach',
      'mustard green',
      'sarson',
      'bathua',
      'chenopodium',
      'brinjal',
      'brinjals',
      'carrot',
      'carrots',
      'bean',
      'beans',
      'pea',
      'peas',
      'cabbage',
      'cabbages',
      'cauliflower',
      'cauliflowers',
      'drumstick',
      'vegetable',
      'herb',
    ])) {
      return ShoppingCategory.produce;
    }

    return ShoppingCategory.other;
  }

  static final RegExp _connector = RegExp(
    r'\b(?:and|or|plus)\b',
    caseSensitive: false,
  );
  static final RegExp _parenthetical = RegExp(r'\(([^)]*)\)');

  static bool _isCompound(String line) {
    if (line.contains(':')) return true;
    if (_connector.hasMatch(line)) return true;
    for (final match in _parenthetical.allMatches(line)) {
      if (_connector.hasMatch(match.group(1) ?? '')) return true;
    }
    return false;
  }

  static String _normalizeText(String line) {
    return line
        .toLowerCase()
        .replaceAll(RegExp(r'\s+'), ' ')
        .replaceAll(RegExp(r'[.;,]+$'), '')
        .trim();
  }

  static _ParsedSimple? _parseSimple(String line) {
    if (line.contains(':')) return null;

    // Alternatives hidden in parentheses (`(or sprouted moong)`) make a line
    // ambiguous, so keep the whole line separate.
    for (final match in _parenthetical.allMatches(line)) {
      if (_connector.hasMatch(match.group(1) ?? '')) return null;
    }

    final withoutNotes = line
        .replaceAll(_parenthetical, ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (withoutNotes.isEmpty) return null;

    final commaIndex = withoutNotes.indexOf(',');
    final base = (commaIndex >= 0
            ? withoutNotes.substring(0, commaIndex)
            : withoutNotes)
        .trim();
    final suffix = commaIndex >= 0
        ? withoutNotes.substring(commaIndex + 1).trim()
        : '';
    if (base.isEmpty) return null;
    if (suffix.isNotEmpty && !_isPrepSuffix(suffix)) return null;
    if (_connector.hasMatch(base)) return null;
    if (base.contains(';') || base.contains('&')) return null;

    final parsed = IngredientParser.parseLeading(base);
    if (parsed == null || parsed.remainder.isEmpty) return null;
    if (RegExp(r'\d').hasMatch(parsed.remainder)) return null;

    final cleaned = _cleanName(parsed.remainder);
    if (cleaned.isEmpty) return null;

    final tokens = cleaned.split(' ');
    final last = tokens.removeLast();
    final singularLast = _pluralToSingular[last] ?? last;
    final pluralLast = _singularToPlural[singularLast];
    final singularName = <String>[...tokens, singularLast].join(' ');
    final preferPlural = singularLast != last;
    final pluralName = pluralLast == null
        ? singularName
        : <String>[...tokens, pluralLast].join(' ');
    final category = categorize(singularName);

    return _ParsedSimple(
      unit: parsed.unit,
      value: parsed.value,
      rangeEnd: parsed.rangeEnd,
      singularName: singularName,
      pluralName: pluralName,
      preferPlural: preferPlural,
      category: category,
    );
  }

  static String _cleanName(String remainder) {
    var name = remainder
        .toLowerCase()
        .replaceAll(RegExp(r'\s+'), ' ')
        .replaceAll(RegExp(r'[.,;:]+'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    final words = name.split(' ');
    var start = 0;
    while (start < words.length - 1 && _leadingAdjectives.contains(words[start])) {
      start++;
    }
    name = words.sublist(start).join(' ').trim();
    return name;
  }

  static const Set<String> _leadingAdjectives = <String>{
    'small',
    'medium',
    'large',
    'big',
    'fresh',
    'dried',
    'ripe',
    'whole',
  };

  static const Map<String, String> _singularToPlural = <String, String>{
    'onion': 'onions',
    'tomato': 'tomatoes',
    'potato': 'potatoes',
    'carrot': 'carrots',
    'chilli': 'chillies',
    'brinjal': 'brinjals',
    'lemon': 'lemons',
    'clove': 'cloves',
    'leaf': 'leaves',
    'bean': 'beans',
    'pea': 'peas',
    'chickpea': 'chickpeas',
    'cardamom': 'cardamoms',
    'pod': 'pods',
    'strand': 'strands',
    'puri': 'puris',
    'bag': 'bags',
    'cashew': 'cashews',
    'raisin': 'raisins',
    'peanut': 'peanuts',
    'almond': 'almonds',
    'pistachio': 'pistachios',
    'peppercorn': 'peppercorns',
    'shallot': 'shallots',
    'steak': 'steaks',
    'seed': 'seeds',
    'ball': 'balls',
    'green': 'greens',
  };

  static final Map<String, String> _pluralToSingular = <String, String>{
    for (final entry in _singularToPlural.entries) entry.value: entry.key,
  };

  static const Set<String> _prepSuffixWords = <String>{
    'thinly',
    'finely',
    'roughly',
    'coarsely',
    'lightly',
    'well',
    'extra',
    'chopped',
    'sliced',
    'slit',
    'quartered',
    'peeled',
    'cubed',
    'grated',
    'mashed',
    'pureed',
    'crushed',
    'powdered',
    'melted',
    'whisked',
    'sifted',
    'soaked',
    'boiled',
    'cut',
    'washed',
    'dried',
    'roasted',
    'fried',
    'minced',
    'deseeded',
    'seeded',
    'and',
    'or',
    'for',
    'into',
    'pieces',
    'bite-sized',
    'medium',
    'hours',
    'hour',
    'minutes',
    'minute',
    'filling',
    'garnish',
    'tempering',
    'chokha',
    'crispness',
    'optional',
    'colour',
    'color',
    'lengthwise',
    'rings',
    'rounds',
    'the',
  };

  static bool _isPrepSuffix(String suffix) {
    final tokens = suffix
        .toLowerCase()
        .split(RegExp(r'\s+'))
        .map((token) => token.replaceAll(RegExp(r'[^a-z0-9-]'), ''))
        .where((token) => token.isNotEmpty)
        .toList();
    if (tokens.isEmpty) return true;
    for (final token in tokens) {
      if (RegExp(r'^\d+$').hasMatch(token)) continue;
      if (!_prepSuffixWords.contains(token)) return false;
    }
    return true;
  }
}

class _ParsedSimple {
  const _ParsedSimple({
    required this.unit,
    required this.value,
    required this.rangeEnd,
    required this.singularName,
    required this.pluralName,
    required this.preferPlural,
    required this.category,
  });

  final String? unit;
  final double value;
  final double? rangeEnd;
  final String singularName;
  final String pluralName;
  final bool preferPlural;
  final ShoppingCategory category;
}

class _NumericAccumulator {
  _NumericAccumulator({
    required this.unit,
    required this.singularName,
    required this.pluralName,
    required this.category,
    required this.preferPlural,
  });

  final String? unit;
  final String singularName;
  final String pluralName;
  final ShoppingCategory category;
  bool preferPlural;

  double lower = 0;
  double upper = 0;
  bool hasRange = false;

  void add(_ParsedSimple parsed, int occurrences) {
    final count = occurrences.toDouble();
    final low = parsed.value * count;
    final high = (parsed.rangeEnd ?? parsed.value) * count;
    lower += low;
    upper += high;
    if (parsed.rangeEnd != null) hasRange = true;
    if (parsed.preferPlural) preferPlural = true;
  }

  String get displayText {
    final showRange = hasRange && (upper - lower).abs() > 0.0001;
    final quantityText = showRange
        ? '${IngredientParser.formatQuantity(lower)} to '
            '${IngredientParser.formatQuantity(upper)}'
        : IngredientParser.formatQuantity(lower);
    final amountForPlural = showRange ? upper : lower;
    final String name;
    if (amountForPlural > 1.0001) {
      name = pluralName;
    } else if (unit == null) {
      name = (amountForPlural - 1).abs() <= 0.0001
          ? singularName
          : (preferPlural ? pluralName : singularName);
    } else {
      // With a unit (`1 cup shallots`, `1/2 cup green peas`) keep the plural
      // form when the ingredient name was plural in the source line.
      name = preferPlural ? pluralName : singularName;
    }
    if (unit == null) {
      return '$quantityText $name';
    }
    final unitLabel = IngredientParser.unitLabel(
      unit!,
      plural: amountForPlural > 1.0001,
    );
    return '$quantityText $unitLabel $name';
  }
}

class _TextAccumulator {
  _TextAccumulator(this.line, this.category);

  final String line;
  final ShoppingCategory category;
  int count = 0;

  String get displayText => count > 1 ? '$line × $count' : line;
}

class _ItemDraft {
  const _ItemDraft({
    required this.autoKey,
    required this.text,
    required this.category,
    required this.sequence,
  });

  final String autoKey;
  final String text;
  final ShoppingCategory category;
  final int sequence;
}
