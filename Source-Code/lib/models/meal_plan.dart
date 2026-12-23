import 'package:flutter/foundation.dart';

/// Meal slots available on each day of the weekly planner.
enum MealSlot {
  breakfast('breakfast', 'Breakfast'),
  lunch('lunch', 'Lunch'),
  dinner('dinner', 'Dinner'),
  snacks('snacks', 'Snacks');

  const MealSlot(this.id, this.label);

  final String id;
  final String label;

  static MealSlot? fromId(String? value) {
    for (final slot in MealSlot.values) {
      if (slot.id == value) return slot;
    }
    return null;
  }
}

/// Date helpers for the offline weekly meal planner. All dates are local
/// calendar days with the time component stripped.
abstract final class MealPlanDate {
  static const List<String> weekdayShort = <String>[
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];

  static const List<String> weekdayLong = <String>[
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  static const List<String> monthShort = <String>[
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  static DateTime dateOnly(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  static DateTime today() => dateOnly(DateTime.now());

  static DateTime addDays(DateTime date, int days) =>
      DateTime(date.year, date.month, date.day + days);

  /// Monday of the week containing [date].
  static DateTime weekStart(DateTime date) {
    final day = dateOnly(date);
    return addDays(day, -(day.weekday - DateTime.monday));
  }

  static List<DateTime> weekDays(DateTime weekStartDate) {
    final start = weekStart(weekStartDate);
    return List<DateTime>.generate(
      7,
      (index) => addDays(start, index),
      growable: false,
    );
  }

  static String key(DateTime date) {
    final day = dateOnly(date);
    final month = day.month.toString().padLeft(2, '0');
    final dayOfMonth = day.day.toString().padLeft(2, '0');
    return '${day.year.toString().padLeft(4, '0')}-$month-$dayOfMonth';
  }

  static DateTime? tryParseKey(String? value) {
    if (value == null) return null;
    final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(value);
    if (match == null) return null;
    final year = int.parse(match.group(1)!);
    final month = int.parse(match.group(2)!);
    final day = int.parse(match.group(3)!);
    final parsed = DateTime(year, month, day);
    if (parsed.year != year || parsed.month != month || parsed.day != day) {
      return null;
    }
    return parsed;
  }

  /// e.g. `7 – 13 Dec 2026` or `28 Dec 2026 – 3 Jan 2027`.
  static String formatWeekRange(DateTime weekStartDate) {
    final start = weekStart(weekStartDate);
    final end = addDays(start, 6);
    final sameMonth = start.month == end.month && start.year == end.year;
    final startLabel = '${start.day}${sameMonth ? '' : ' ${monthShort[start.month - 1]}'}';
    final endLabel = '${end.day} ${monthShort[end.month - 1]} ${end.year}';
    if (start.year != end.year) {
      return '${start.day} ${monthShort[start.month - 1]} ${start.year} – $endLabel';
    }
    return '$startLabel – $endLabel';
  }

  /// e.g. `Mon, 7 Dec`.
  static String formatDayShort(DateTime date) {
    final day = dateOnly(date);
    return '${weekdayShort[day.weekday - 1]}, ${day.day} ${monthShort[day.month - 1]}';
  }

  /// e.g. `Monday, 7 December 2026`.
  static String formatDayLong(DateTime date) {
    final day = dateOnly(date);
    return '${weekdayLong[day.weekday - 1]}, ${day.day} '
        '${_monthLong[day.month - 1]} ${day.year}';
  }

  static const List<String> _monthLong = <String>[
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];
}

/// One planned recipe in a specific day and meal slot.
///
/// A slot holds at most one recipe, which keeps the planner unambiguous and
/// avoids duplicate entries for the same recipe in the same meal.
@immutable
class MealPlanEntry {
  MealPlanEntry({
    required DateTime date,
    required this.slot,
    required this.recipeId,
  }) : date = MealPlanDate.dateOnly(date);

  final DateTime date;
  final MealSlot slot;
  final String recipeId;

  String get dateKey => MealPlanDate.key(date);

  /// Stable identifier: one entry per (date, slot).
  String get id => '$dateKey|${slot.id}';

  bool isFor(DateTime day, MealSlot mealSlot) =>
      slot == mealSlot && dateKey == MealPlanDate.key(day);

  MealPlanEntry copyWith({
    DateTime? date,
    MealSlot? slot,
    String? recipeId,
  }) {
    return MealPlanEntry(
      date: date ?? this.date,
      slot: slot ?? this.slot,
      recipeId: recipeId ?? this.recipeId,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'date': dateKey,
        'slot': slot.id,
        'recipeId': recipeId,
      };

  static MealPlanEntry? tryFromJson(Map<String, dynamic> json) {
    final date = MealPlanDate.tryParseKey(json['date'] as String?);
    final slot = MealSlot.fromId(json['slot'] as String?);
    final recipeId = json['recipeId'] as String?;
    if (date == null || slot == null || recipeId == null || recipeId.isEmpty) {
      return null;
    }
    return MealPlanEntry(date: date, slot: slot, recipeId: recipeId);
  }

  Map<String, Object?> toMap() => <String, Object?>{
        'plan_date': dateKey,
        'slot': slot.id,
        'recipe_id': recipeId,
      };

  static MealPlanEntry? tryFromMap(Map<String, Object?> map) {
    final date = MealPlanDate.tryParseKey(map['plan_date'] as String?);
    final slot = MealSlot.fromId(map['slot'] as String?);
    final recipeId = map['recipe_id'] as String?;
    if (date == null || slot == null || recipeId == null || recipeId.isEmpty) {
      return null;
    }
    return MealPlanEntry(date: date, slot: slot, recipeId: recipeId);
  }

  @override
  bool operator ==(Object other) {
    return other is MealPlanEntry &&
        other.dateKey == dateKey &&
        other.slot == slot &&
        other.recipeId == recipeId;
  }

  @override
  int get hashCode => Object.hash(dateKey, slot, recipeId);

  @override
  String toString() => 'MealPlanEntry($dateKey, ${slot.id}, $recipeId)';
}
