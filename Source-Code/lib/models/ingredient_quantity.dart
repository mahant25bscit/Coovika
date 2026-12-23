import 'package:flutter/foundation.dart';

/// A numeric quantity parsed from the beginning of a free-text ingredient line.
///
/// Ingredient lines in the bundled sample catalogue are written for people
/// (e.g. `1/2 cup thick poha (flattened rice)` or `10 to 12 curry leaves`).
/// This model captures only the leading numeric quantity, optional unit and the
/// untouched remainder so quantities can be scaled for display without ever
/// mutating the stored recipe text.
@immutable
class IngredientQuantity {
  const IngredientQuantity({
    required this.value,
    this.rangeEnd,
    this.unit,
    required this.remainder,
  });

  /// Leading quantity, or the lower bound for a range.
  final double value;

  /// Upper bound when the ingredient is written as a range (`10 to 12`).
  final double? rangeEnd;

  /// Canonical unit key (see `IngredientParser.unitPlurals`) or null when the
  /// ingredient is counted directly (`2 onions`).
  final String? unit;

  /// Everything after the quantity and unit, kept verbatim.
  final String remainder;

  bool get isRange => rangeEnd != null;

  IngredientQuantity scaled(double factor) {
    return IngredientQuantity(
      value: value * factor,
      rangeEnd: rangeEnd == null ? null : rangeEnd! * factor,
      unit: unit,
      remainder: remainder,
    );
  }

  @override
  bool operator ==(Object other) {
    return other is IngredientQuantity &&
        other.value == value &&
        other.rangeEnd == rangeEnd &&
        other.unit == unit &&
        other.remainder == remainder;
  }

  @override
  int get hashCode => Object.hash(value, rangeEnd, unit, remainder);

  @override
  String toString() =>
      'IngredientQuantity($value${rangeEnd == null ? '' : '..$rangeEnd'}, '
      'unit: $unit, remainder: $remainder)';
}
