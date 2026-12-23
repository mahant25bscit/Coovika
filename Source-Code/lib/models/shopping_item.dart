import 'package:flutter/foundation.dart';

/// Groupings used to keep the shopping list easy to scan in a shop.
enum ShoppingCategory {
  produce('produce', 'Vegetables & Herbs'),
  fruits('fruits', 'Fruits'),
  dairy('dairy', 'Dairy & Eggs'),
  grainsAndPulses('grains_pulses', 'Grains, Pulses & Flour'),
  spices('spices', 'Spices & Seasonings'),
  meatAndFish('meat_fish', 'Fish & Meat'),
  oilsAndCondiments('oils_condiments', 'Oils, Ghee & Condiments'),
  other('other', 'Pantry & Other');

  const ShoppingCategory(this.id, this.label);

  final String id;
  final String label;

  static ShoppingCategory fromId(String? value) {
    for (final category in ShoppingCategory.values) {
      if (category.id == value) return category;
    }
    return ShoppingCategory.other;
  }
}

/// Where a shopping-list item came from. Only [planned] items are refreshed
/// when the list is regenerated from the weekly meal plan; [manual] items are
/// always kept.
enum ShoppingItemSource {
  planned('planned'),
  manual('manual');

  const ShoppingItemSource(this.id);

  final String id;

  static ShoppingItemSource fromId(String? value) {
    return value == manual.id ? manual : planned;
  }
}

/// A single checkable line on the offline shopping list.
@immutable
class ShoppingItem {
  const ShoppingItem({
    required this.id,
    required this.text,
    required this.category,
    required this.source,
    this.autoKey,
    this.isChecked = false,
    this.createdAt = 0,
  });

  final String id;

  /// Display text, e.g. `3 cups thick poha` or `Salt to taste × 4`.
  final String text;
  final ShoppingCategory category;
  final ShoppingItemSource source;

  /// Stable grouping key for auto-generated items. Used to preserve checked
  /// state and merge quantities when regenerating from the meal plan.
  final String? autoKey;
  final bool isChecked;

  /// Ordering tie-breaker (also persisted).
  final int createdAt;

  bool get isManual => source == ShoppingItemSource.manual;

  ShoppingItem copyWith({
    String? id,
    String? text,
    ShoppingCategory? category,
    ShoppingItemSource? source,
    String? autoKey,
    bool? isChecked,
    int? createdAt,
  }) {
    return ShoppingItem(
      id: id ?? this.id,
      text: text ?? this.text,
      category: category ?? this.category,
      source: source ?? this.source,
      autoKey: autoKey ?? this.autoKey,
      isChecked: isChecked ?? this.isChecked,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'text': text,
        'category': category.id,
        'source': source.id,
        'autoKey': autoKey,
        'isChecked': isChecked,
        'createdAt': createdAt,
      };

  static ShoppingItem? tryFromJson(Map<String, dynamic> json) {
    final id = json['id'] as String?;
    final text = json['text'] as String?;
    if (id == null || id.isEmpty || text == null || text.trim().isEmpty) {
      return null;
    }
    return ShoppingItem(
      id: id,
      text: text,
      category: ShoppingCategory.fromId(json['category'] as String?),
      source: ShoppingItemSource.fromId(json['source'] as String?),
      autoKey: json['autoKey'] as String?,
      isChecked: json['isChecked'] == true,
      createdAt: (json['createdAt'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, Object?> toMap() => <String, Object?>{
        'id': id,
        'text': text,
        'category': category.id,
        'source': source.id,
        'auto_key': autoKey,
        'is_checked': isChecked ? 1 : 0,
        'created_at': createdAt,
      };

  static ShoppingItem? tryFromMap(Map<String, Object?> map) {
    final id = map['id'] as String?;
    final text = map['text'] as String?;
    if (id == null || id.isEmpty || text == null || text.trim().isEmpty) {
      return null;
    }
    final checkedValue = map['is_checked'];
    return ShoppingItem(
      id: id,
      text: text,
      category: ShoppingCategory.fromId(map['category'] as String?),
      source: ShoppingItemSource.fromId(map['source'] as String?),
      autoKey: map['auto_key'] as String?,
      isChecked: checkedValue == true || checkedValue == 1,
      createdAt: (map['created_at'] as num?)?.toInt() ?? 0,
    );
  }

  @override
  bool operator ==(Object other) {
    return other is ShoppingItem &&
        other.id == id &&
        other.text == text &&
        other.category == category &&
        other.source == source &&
        other.autoKey == autoKey &&
        other.isChecked == isChecked &&
        other.createdAt == createdAt;
  }

  @override
  int get hashCode => Object.hash(
        id,
        text,
        category,
        source,
        autoKey,
        isChecked,
        createdAt,
      );

  @override
  String toString() => 'ShoppingItem($id, $text, checked: $isChecked)';
}
