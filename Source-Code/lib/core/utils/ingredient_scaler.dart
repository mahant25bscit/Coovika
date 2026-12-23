import '../../models/ingredient_quantity.dart';

/// Parses and formats the leading quantity of free-text ingredient lines.
///
/// Cookiva's sample catalogue stores ingredients as human-readable text. This
/// parser understands only the unambiguous leading numeric quantity (including
/// simple fractions, decimals, unicode fractions and `x to y` ranges) and a
/// small set of cooking units. Anything else is left untouched so text
/// quantities such as `Salt to taste`, `A pinch of asafoetida` or
/// `Juice of half a lemon` are never given misleading numbers.
abstract final class IngredientParser {
  static const Map<String, String> _unitAliases = <String, String>{
    'cup': 'cup',
    'cups': 'cup',
    'tablespoon': 'tablespoon',
    'tablespoons': 'tablespoon',
    'tbsp': 'tablespoon',
    'tbsps': 'tablespoon',
    'teaspoon': 'teaspoon',
    'teaspoons': 'teaspoon',
    'tsp': 'teaspoon',
    'tsps': 'teaspoon',
    'g': 'g',
    'gram': 'g',
    'grams': 'g',
    'kg': 'kg',
    'kilogram': 'kg',
    'kilograms': 'kg',
    'ml': 'ml',
    'millilitre': 'ml',
    'millilitres': 'ml',
    'milliliter': 'ml',
    'milliliters': 'ml',
    'l': 'litre',
    'litre': 'litre',
    'litres': 'litre',
    'liter': 'litre',
    'liters': 'litre',
    'piece': 'piece',
    'pieces': 'piece',
    'inch': 'inch',
    'inches': 'inch',
    'pinch': 'pinch',
    'pinches': 'pinch',
    'clove': 'clove',
    'cloves': 'clove',
    'sprig': 'sprig',
    'sprigs': 'sprig',
    'bunch': 'bunch',
    'bunches': 'bunch',
    'can': 'can',
    'cans': 'can',
    'packet': 'packet',
    'packets': 'packet',
    'slice': 'slice',
    'slices': 'slice',
  };

  static const Map<String, String> _unitSingular = <String, String>{
    'cup': 'cup',
    'tablespoon': 'tablespoon',
    'teaspoon': 'teaspoon',
    'g': 'g',
    'kg': 'kg',
    'ml': 'ml',
    'litre': 'litre',
    'piece': 'piece',
    'inch': 'inch',
    'pinch': 'pinch',
    'clove': 'clove',
    'sprig': 'sprig',
    'bunch': 'bunch',
    'can': 'can',
    'packet': 'packet',
    'slice': 'slice',
  };

  static const Map<String, String> _unitPlural = <String, String>{
    'cup': 'cups',
    'tablespoon': 'tablespoons',
    'teaspoon': 'teaspoons',
    'g': 'g',
    'kg': 'kg',
    'ml': 'ml',
    'litre': 'litres',
    'piece': 'pieces',
    'inch': 'inches',
    'pinch': 'pinches',
    'clove': 'cloves',
    'sprig': 'sprigs',
    'bunch': 'bunches',
    'can': 'cans',
    'packet': 'packets',
    'slice': 'slices',
  };

  static const Map<String, double> _unicodeFractions = <String, double>{
    '½': 0.5,
    '¼': 0.25,
    '¾': 0.75,
    '⅓': 1 / 3,
    '⅔': 2 / 3,
    '⅛': 0.125,
    '⅜': 0.375,
    '⅝': 0.625,
    '⅞': 0.875,
  };

  static const Set<String> _sizeAdjectives = <String>{
    'small',
    'medium',
    'large',
    'big',
    'fresh',
    'dried',
    'red',
    'green',
    'black',
    'white',
    'whole',
    'ripe',
    'thin',
    'thick',
    'tiny',
  };

  static const Map<String, String> _pluralNouns = <String, String>{
    'onion': 'onions',
    'tomato': 'tomatoes',
    'potato': 'potatoes',
    'carrot': 'carrots',
    'chilli': 'chillies',
    'brinjal': 'brinjals',
    'lemon': 'lemons',
    'clove': 'cloves',
    'piece': 'pieces',
    'ball': 'balls',
  };

  static final RegExp _leadingQuantity = RegExp(
    r'^(?:(\d+)\s+(\d+)\s*\/\s*(\d+)|(\d+)\s*\/\s*(\d+)|(\d+(?:\.\d+)?)|([½¼¾⅓⅔⅛⅜⅝⅞]))',
  );

  static final RegExp _singleQuantity = RegExp(
    r'^(?:(\d+)\s*\/\s*(\d+)|(\d+(?:\.\d+)?)|([½¼¾⅓⅔⅛⅜⅝⅞]))',
  );

  static final RegExp _rangeSeparator = RegExp(
    r'^\s*(?:to|–|—|-)\s*',
    caseSensitive: false,
  );

  static final RegExp _unitWord = RegExp(r'^\s*([A-Za-z]+)(?=\s|$|[,;:)])');

  /// Parses a leading numeric quantity (and optional unit) from [text].
  ///
  /// Returns `null` when the line does not begin with a numeric quantity.
  static IngredientQuantity? parseLeading(String text) {
    final input = text.trimLeft();
    if (input.isEmpty) return null;
    final match = _leadingQuantity.firstMatch(input);
    if (match == null) return null;
    final value = _quantityFromMatch(match);
    if (value == null) return null;

    var rest = input.substring(match.end);
    // Reject attached unicode fractions such as `1½` or `2¾`: they are not
    // plain mixed numbers and scaling only the whole part would be misleading.
    if (rest.isNotEmpty && _unicodeFractions.containsKey(rest[0])) {
      return null;
    }
    double? rangeEnd;
    final separator = _rangeSeparator.firstMatch(rest);
    if (separator != null) {
      final afterSeparator = rest.substring(separator.end);
      final second = _singleQuantity.firstMatch(afterSeparator);
      if (second != null) {
        final endValue = _singleValue(second);
        if (endValue != null) {
          rangeEnd = endValue;
          rest = afterSeparator.substring(second.end);
        }
      }
    }

    String? unit;
    final unitMatch = _unitWord.firstMatch(rest);
    if (unitMatch != null) {
      final canonical = _unitAliases[unitMatch.group(1)!.toLowerCase()];
      if (canonical != null) {
        final afterUnit = rest.substring(unitMatch.end);
        // "3 cloves" (the spice) is a counted item, not three units of
        // something; only treat "cloves" as a unit when an item follows
        // (e.g. "4 cloves garlic").
        if (canonical == 'clove' && afterUnit.trim().isEmpty) {
          unit = null;
        } else {
          unit = canonical;
          rest = afterUnit;
        }
      }
    }

    return IngredientQuantity(
      value: value,
      rangeEnd: rangeEnd,
      unit: unit,
      remainder: rest.trim(),
    );
  }

  static double? _quantityFromMatch(RegExpMatch match) {
    if (match.group(1) != null) {
      final whole = double.parse(match.group(1)!);
      final numerator = double.parse(match.group(2)!);
      final denominator = double.parse(match.group(3)!);
      if (denominator == 0) return null;
      return whole + numerator / denominator;
    }
    if (match.group(4) != null) {
      final numerator = double.parse(match.group(4)!);
      final denominator = double.parse(match.group(5)!);
      if (denominator == 0) return null;
      return numerator / denominator;
    }
    if (match.group(6) != null) {
      return double.tryParse(match.group(6)!);
    }
    if (match.group(7) != null) {
      return _unicodeFractions[match.group(7)!];
    }
    return null;
  }

  static double? _singleValue(RegExpMatch match) {
    if (match.group(1) != null) {
      final numerator = double.parse(match.group(1)!);
      final denominator = double.parse(match.group(2)!);
      if (denominator == 0) return null;
      return numerator / denominator;
    }
    if (match.group(3) != null) return double.tryParse(match.group(3)!);
    if (match.group(4) != null) return _unicodeFractions[match.group(4)!];
    return null;
  }

  /// Canonical lowercase unit key for [word], or `null` if it is not a unit.
  static String? canonicalUnit(String word) =>
      _unitAliases[word.toLowerCase()];

  /// Human readable label for a canonical unit.
  static String unitLabel(String canonicalUnit, {required bool plural}) {
    final table = plural ? _unitPlural : _unitSingular;
    return table[canonicalUnit] ?? canonicalUnit;
  }

  /// Formats a scaled same-unit quantity as a clean integer, simple fraction /
  /// mixed number, or trimmed decimal.
  static String formatQuantity(double value) {
    if (value.isNaN || value.isInfinite) return value.toString();
    if (value.abs() < 0.0001) return '0';
    final rounded = value.roundToDouble();
    if ((value - rounded).abs() < 0.005) return rounded.toInt().toString();

    if (value.abs() >= 20) {
      if (value.abs() >= 100) return value.round().toString();
      final oneDecimal = (value * 10).round() / 10;
      return _trimDecimal(oneDecimal, 1);
    }

    // Prefer familiar cooking fractions (halves, thirds, quarters, fifths,
    // sixths, eighths, ninths, twelfths and sixteenths) when the scaled value
    // is close to one.
    var bestNumerator = 0;
    var bestDenominator = 1;
    var bestError = double.infinity;
    for (final denominator in const <int>[2, 3, 4, 5, 6, 8, 9, 12, 16]) {
      final numerator = (value * denominator).round();
      if (numerator <= 0) continue;
      final error = (value - numerator / denominator).abs();
      if (error < bestError - 1e-9 ||
          ((error - bestError).abs() <= 1e-9 &&
              denominator < bestDenominator)) {
        bestError = error;
        bestNumerator = numerator;
        bestDenominator = denominator;
      }
    }
    if (bestNumerator > 0 && bestError <= 0.01) {
      final whole = bestNumerator ~/ bestDenominator;
      final remainder = bestNumerator % bestDenominator;
      if (remainder == 0) return whole.toString();
      if (whole == 0) return '$remainder/$bestDenominator';
      return '$whole $remainder/$bestDenominator';
    }
    return _trimDecimal(value, 2);
  }

  static String _trimDecimal(double value, int places) {
    final fixed = value.toStringAsFixed(places);
    if (!fixed.contains('.')) return fixed;
    return fixed.replaceFirst(RegExp(r'\.?0+$'), '');
  }

  /// Pluralises the leading countable noun of [remainder] when safe to do so.
  ///
  /// Only a small allow-list of nouns in the bundled catalogue is touched, so
  /// uncountable or descriptive text is preserved unchanged.
  static String pluralizeRemainder(String remainder) {
    final words = RegExp(r'[A-Za-z]+(?:-[A-Za-z]+)?').allMatches(remainder).toList();
    for (var i = 0; i < words.length; i++) {
      final word = words[i].group(0)!;
      final lower = word.toLowerCase();
      if (_sizeAdjectives.contains(lower) || lower.endsWith('-sized')) {
        continue;
      }
      if (lower == 'bay' &&
          i + 1 < words.length &&
          words[i + 1].group(0)!.toLowerCase() == 'leaf') {
        final replacement = _matchCase(word, 'bay leaves');
        return remainder.replaceRange(
          words[i].start,
          words[i + 1].end,
          replacement,
        );
      }
      final plural = _pluralNouns[lower];
      if (plural != null) {
        return remainder.replaceRange(
          words[i].start,
          words[i].end,
          _matchCase(word, plural),
        );
      }
      break;
    }
    return remainder;
  }

  static String _matchCase(String original, String replacement) {
    if (original.isEmpty || original == original.toLowerCase()) {
      return replacement;
    }
    if (original[0] == original[0].toUpperCase()) {
      return replacement[0].toUpperCase() + replacement.substring(1);
    }
    return replacement;
  }
}

/// Scales ingredient lines for display without mutating the stored recipe.
abstract final class IngredientScaler {
  static const int minServings = 1;
  static const int maxServings = 12;

  /// Returns ingredient lines scaled from [originalServings] to
  /// [targetServings]. At the original serving count the original strings are
  /// returned verbatim.
  static List<String> scaleIngredients(
    List<String> ingredients, {
    required int originalServings,
    required int targetServings,
  }) {
    if (originalServings <= 0 ||
        targetServings <= 0 ||
        targetServings == originalServings) {
      return List<String>.of(ingredients);
    }
    final factor = targetServings / originalServings;
    return ingredients
        .map((line) => scaleLine(line, factor))
        .toList(growable: false);
  }

  /// Scales every numeric quantity in a possibly compound ingredient line.
  ///
  /// Lines are split on ` and ` / ` or ` so that each numeric component is
  /// scaled independently while text components (`a pinch of salt`) stay
  /// untouched. A leading preparation prefix such as `For the masala:` is
  /// preserved.
  static String scaleLine(String line, double factor) {
    if (factor == 1.0 || line.trim().isEmpty) return line;
    final connector = RegExp(r'\s+(?:and|or)\s+', caseSensitive: false);
    final buffer = StringBuffer();
    var start = 0;
    for (final match in connector.allMatches(line)) {
      buffer.write(_scaleSegment(line.substring(start, match.start), factor));
      buffer.write(match.group(0));
      start = match.end;
    }
    buffer.write(_scaleSegment(line.substring(start), factor));
    return buffer.toString();
  }

  static final RegExp _prefixPattern = RegExp(r'^([^:]{1,48}:\s+)(.+)$');

  static String _scaleSegment(String segment, double factor) {
    if (segment.trim().isEmpty) return segment;
    final prefixMatch = _prefixPattern.firstMatch(segment);
    if (prefixMatch != null) {
      final rest = prefixMatch.group(2)!;
      if (IngredientParser.parseLeading(rest) != null) {
        return '${prefixMatch.group(1)}${_scaleSimple(rest, factor)}';
      }
    }
    return _scaleSimple(segment, factor);
  }

  static String _scaleSimple(String segment, double factor) {
    final parsed = IngredientParser.parseLeading(segment);
    if (parsed == null) return segment;
    final scaled = parsed.scaled(factor);
    final parts = <String>[];
    if (scaled.isRange) {
      parts.add(
        '${IngredientParser.formatQuantity(scaled.value)} to '
        '${IngredientParser.formatQuantity(scaled.rangeEnd!)}',
      );
    } else {
      parts.add(IngredientParser.formatQuantity(scaled.value));
    }
    if (scaled.unit != null) {
      final plural = (scaled.rangeEnd ?? scaled.value) > 1.0001;
      parts.add(
        IngredientParser.unitLabel(scaled.unit!, plural: plural),
      );
    }
    var remainder = scaled.remainder;
    if (remainder.isNotEmpty) {
      if (scaled.unit == null &&
          !parsed.isRange &&
          parsed.value == 1 &&
          scaled.value > 1.0001) {
        remainder = IngredientParser.pluralizeRemainder(remainder);
      }
      parts.add(remainder);
    }
    return parts.join(' ');
  }
}
