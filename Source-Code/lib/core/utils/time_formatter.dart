/// Formats cooking durations in a friendly, readable way.
abstract final class TimeFormatter {
  /// Formats a number of minutes, e.g. `45` -> `45 min`,
  /// `60` -> `1 hr`, `75` -> `1 hr 15 min`.
  static String formatMinutes(int minutes) {
    if (minutes <= 0) return '0 min';
    if (minutes < 60) return '$minutes min';
    final hours = minutes ~/ 60;
    final remaining = minutes % 60;
    final hourLabel = hours == 1 ? '1 hr' : '$hours hr';
    return remaining == 0 ? hourLabel : '$hourLabel $remaining min';
  }

  /// Total time for a recipe in minutes.
  static int totalMinutes(int preparationTime, int cookingTime) =>
      preparationTime + cookingTime;

  /// Human friendly pluralisation for counts, e.g. `1 serving`, `4 servings`.
  static String servings(int count) => count == 1 ? '1 serving' : '$count servings';
}
