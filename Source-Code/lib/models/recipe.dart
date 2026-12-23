import 'dart:convert';

import 'package:flutter/foundation.dart';

/// Immutable model describing a traditional recipe in Cookiva.
@immutable
class Recipe {
  const Recipe({
    required this.id,
    required this.name,
    required this.description,
    required this.image,
    required this.category,
    required this.region,
    required this.culturalOrigin,
    required this.preparationTime,
    required this.cookingTime,
    required this.servings,
    required this.ingredients,
    required this.instructions,
    required this.cookingTips,
    required this.isVegetarian,
    required this.isFeatured,
    required this.isPopular,
    required this.createdAt,
    this.stepTimers = const <int, int>{},
  });

  final String id;
  final String name;
  final String description;

  /// Asset path of the bundled offline dish artwork.
  final String image;

  /// Category id (see `SampleCategories`).
  final String category;
  final String region;
  final String culturalOrigin;

  /// Preparation time in minutes.
  final int preparationTime;

  /// Cooking time in minutes.
  final int cookingTime;
  final int servings;
  final List<String> ingredients;
  final List<String> instructions;
  final List<String> cookingTips;
  final bool isVegetarian;
  final bool isFeatured;
  final bool isPopular;
  final DateTime createdAt;

  /// Explicit suggested timer durations (in minutes) keyed by zero-based
  /// instruction step index. Only steps with a clear, meaningful duration in
  /// the bundled sample data carry metadata; other steps can still use a
  /// manually set timer in Guided Cooking Mode.
  final Map<int, int> stepTimers;

  /// Suggested timer for [stepIndex] in minutes, or `null` when none is set.
  int? timerMinutesForStep(int stepIndex) => stepTimers[stepIndex];

  int get totalTimeMinutes => preparationTime + cookingTime;

  Recipe copyWith({
    String? id,
    String? name,
    String? description,
    String? image,
    String? category,
    String? region,
    String? culturalOrigin,
    int? preparationTime,
    int? cookingTime,
    int? servings,
    List<String>? ingredients,
    List<String>? instructions,
    List<String>? cookingTips,
    bool? isVegetarian,
    bool? isFeatured,
    bool? isPopular,
    DateTime? createdAt,
    Map<int, int>? stepTimers,
  }) {
    return Recipe(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      image: image ?? this.image,
      category: category ?? this.category,
      region: region ?? this.region,
      culturalOrigin: culturalOrigin ?? this.culturalOrigin,
      preparationTime: preparationTime ?? this.preparationTime,
      cookingTime: cookingTime ?? this.cookingTime,
      servings: servings ?? this.servings,
      ingredients: ingredients ?? this.ingredients,
      instructions: instructions ?? this.instructions,
      cookingTips: cookingTips ?? this.cookingTips,
      isVegetarian: isVegetarian ?? this.isVegetarian,
      isFeatured: isFeatured ?? this.isFeatured,
      isPopular: isPopular ?? this.isPopular,
      createdAt: createdAt ?? this.createdAt,
      stepTimers: stepTimers ?? this.stepTimers,
    );
  }

  static Map<String, int> _encodeStepTimers(Map<int, int> timers) =>
      <String, int>{
        for (final entry in timers.entries) '${entry.key}': entry.value,
      };

  /// JSON-safe representation (booleans stay booleans, lists stay lists).
  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'name': name,
        'description': description,
        'image': image,
        'category': category,
        'region': region,
        'culturalOrigin': culturalOrigin,
        'preparationTime': preparationTime,
        'cookingTime': cookingTime,
        'servings': servings,
        'ingredients': ingredients,
        'instructions': instructions,
        'cookingTips': cookingTips,
        'isVegetarian': isVegetarian,
        'isFeatured': isFeatured,
        'isPopular': isPopular,
        'createdAt': createdAt.toIso8601String(),
        'stepTimers': _encodeStepTimers(stepTimers),
      };

  factory Recipe.fromJson(Map<String, dynamic> json) {
    return Recipe(
      id: json['id'] as String,
      name: json['name'] as String,
      description: json['description'] as String,
      image: json['image'] as String,
      category: json['category'] as String,
      region: json['region'] as String,
      culturalOrigin: json['culturalOrigin'] as String,
      preparationTime: (json['preparationTime'] as num).toInt(),
      cookingTime: (json['cookingTime'] as num).toInt(),
      servings: (json['servings'] as num).toInt(),
      ingredients: List<String>.from(json['ingredients'] as List<dynamic>),
      instructions: List<String>.from(json['instructions'] as List<dynamic>),
      cookingTips: List<String>.from(json['cookingTips'] as List<dynamic>),
      isVegetarian: json['isVegetarian'] as bool,
      isFeatured: json['isFeatured'] as bool,
      isPopular: json['isPopular'] as bool,
      createdAt: DateTime.parse(json['createdAt'] as String),
      stepTimers: _decodeStepTimers(json['stepTimers']),
    );
  }

  /// SQLite-friendly representation. Lists are stored as JSON strings and
  /// booleans as integers.
  Map<String, Object?> toMap() => <String, Object?>{
        'id': id,
        'name': name,
        'description': description,
        'image': image,
        'category': category,
        'region': region,
        'cultural_origin': culturalOrigin,
        'preparation_time': preparationTime,
        'cooking_time': cookingTime,
        'servings': servings,
        'ingredients': jsonEncode(ingredients),
        'instructions': jsonEncode(instructions),
        'cooking_tips': jsonEncode(cookingTips),
        'is_vegetarian': isVegetarian ? 1 : 0,
        'is_featured': isFeatured ? 1 : 0,
        'is_popular': isPopular ? 1 : 0,
        'created_at': createdAt.toIso8601String(),
        'step_timers': jsonEncode(_encodeStepTimers(stepTimers)),
      };

  factory Recipe.fromMap(Map<String, Object?> map) {
    return Recipe(
      id: map['id'] as String,
      name: map['name'] as String,
      description: map['description'] as String,
      image: map['image'] as String,
      category: map['category'] as String,
      region: map['region'] as String,
      culturalOrigin: map['cultural_origin'] as String,
      preparationTime: (map['preparation_time'] as num).toInt(),
      cookingTime: (map['cooking_time'] as num).toInt(),
      servings: (map['servings'] as num).toInt(),
      ingredients: _decodeStringList(map['ingredients']),
      instructions: _decodeStringList(map['instructions']),
      cookingTips: _decodeStringList(map['cooking_tips']),
      isVegetarian: _decodeBool(map['is_vegetarian']),
      isFeatured: _decodeBool(map['is_featured']),
      isPopular: _decodeBool(map['is_popular']),
      createdAt: DateTime.parse(map['created_at'] as String),
      stepTimers: _decodeStepTimers(map['step_timers']),
    );
  }

  static Map<int, int> _decodeStepTimers(Object? value) {
    Object? decoded = value;
    if (decoded is String) {
      if (decoded.isEmpty) return const <int, int>{};
      try {
        decoded = jsonDecode(decoded);
      } catch (_) {
        return const <int, int>{};
      }
    }
    if (decoded is Map) {
      final result = <int, int>{};
      decoded.forEach((key, rawValue) {
        final index = key is int ? key : int.tryParse('$key');
        final minutes = rawValue is num
            ? rawValue.toInt()
            : int.tryParse('$rawValue');
        if (index != null && minutes != null && index >= 0 && minutes > 0) {
          result[index] = minutes;
        }
      });
      return result;
    }
    return const <int, int>{};
  }

  static List<String> _decodeStringList(Object? value) {
    if (value is List) return List<String>.from(value);
    if (value is String) {
      return (jsonDecode(value) as List<dynamic>).cast<String>();
    }
    return const <String>[];
  }

  static bool _decodeBool(Object? value) {
    if (value is bool) return value;
    if (value is num) return value != 0;
    return false;
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Recipe &&
        other.id == id &&
        other.name == name &&
        other.description == description &&
        other.image == image &&
        other.category == category &&
        other.region == region &&
        other.culturalOrigin == culturalOrigin &&
        other.preparationTime == preparationTime &&
        other.cookingTime == cookingTime &&
        other.servings == servings &&
        listEquals(other.ingredients, ingredients) &&
        listEquals(other.instructions, instructions) &&
        listEquals(other.cookingTips, cookingTips) &&
        other.isVegetarian == isVegetarian &&
        other.isFeatured == isFeatured &&
        other.isPopular == isPopular &&
        other.createdAt == createdAt &&
        mapEquals(other.stepTimers, stepTimers);
  }

  @override
  int get hashCode => Object.hash(
        id,
        name,
        description,
        image,
        category,
        region,
        culturalOrigin,
        preparationTime,
        cookingTime,
        servings,
        Object.hashAll(ingredients),
        Object.hashAll(instructions),
        Object.hashAll(cookingTips),
        isVegetarian,
        isFeatured,
        isPopular,
        createdAt,
        Object.hashAllUnordered(
          stepTimers.entries.map((entry) => Object.hash(entry.key, entry.value)),
        ),
      );

  @override
  String toString() => 'Recipe($id, $name)';
}
