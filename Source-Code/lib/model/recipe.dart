import 'cooking_step.dart';
import 'cultural_story.dart';
import 'ingredient.dart';
import 'recipe_category.dart';
import 'recipe_region.dart';

class Recipe {
  const Recipe({
    required this.id,
    required this.name,
    required this.description,
    required this.priceRupees,
    required this.rating,
    this.preparationTimeMinutes = 15,
    this.cookingTimeMinutes = 30,
    this.servings = 4,
    required this.category,
    required this.region,
    required this.culturalStory,
    required this.ingredients,
    required this.steps,
    this.isFeatured = false,
    this.isPopular = false,
    this.isRecent = false,
  });

  final String id;
  final String name;
  final String description;
  final int priceRupees;
  final double rating;
  final int preparationTimeMinutes;
  final int cookingTimeMinutes;
  final int servings;
  final RecipeCategory category;
  final RecipeRegion region;
  final CulturalStory culturalStory;
  final List<Ingredient> ingredients;
  final List<CookingStep> steps;
  final bool isFeatured;
  final bool isPopular;
  final bool isRecent;

  Map<String, Object?> toJson() => <String, Object?>{
    'id': id,
    'name': name,
    'description': description,
    'priceRupees': priceRupees,
    'rating': rating,
    'preparationTimeMinutes': preparationTimeMinutes,
    'cookingTimeMinutes': cookingTimeMinutes,
    'servings': servings,
    'category': category.toJson(),
    'region': region.toJson(),
    'culturalStory': culturalStory.toJson(),
    'ingredients': ingredients
        .map((Ingredient ingredient) => ingredient.toJson())
        .toList(growable: false),
    'steps': steps
        .map((CookingStep step) => step.toJson())
        .toList(growable: false),
    'isFeatured': isFeatured,
    'isPopular': isPopular,
    'isRecent': isRecent,
  };

  factory Recipe.fromJson(Map<String, Object?> json) {
    final Object? id = json['id'];
    final Object? name = json['name'];
    final Object? description = json['description'];
    final Object? priceRupees = json['priceRupees'];
    final Object? rating = json['rating'];
    final Object? preparationTimeMinutes = json['preparationTimeMinutes'];
    final Object? cookingTimeMinutes = json['cookingTimeMinutes'];
    final Object? servings = json['servings'];
    final Object? isFeatured = json['isFeatured'];
    final Object? isPopular = json['isPopular'];
    final Object? isRecent = json['isRecent'];

    if (id is! String ||
        name is! String ||
        description is! String ||
        priceRupees is! int ||
        rating is! num ||
        (preparationTimeMinutes != null && preparationTimeMinutes is! int) ||
        (servings != null && servings is! int) ||
        (cookingTimeMinutes != null && cookingTimeMinutes is! int)) {
      throw const FormatException('Recipe has missing or invalid fields.');
    }
    if ((isFeatured != null && isFeatured is! bool) ||
        (isPopular != null && isPopular is! bool) ||
        (isRecent != null && isRecent is! bool)) {
      throw const FormatException('Recipe flags must be booleans.');
    }
    if (preparationTimeMinutes is int && preparationTimeMinutes < 0 ||
        cookingTimeMinutes is int && cookingTimeMinutes < 0 ||
        servings is int && servings < 1) {
      throw const FormatException(
        'Recipe times cannot be negative and servings must be positive.',
      );
    }

    return Recipe(
      id: id,
      name: name,
      description: description,
      priceRupees: priceRupees,
      rating: rating.toDouble(),
      preparationTimeMinutes: preparationTimeMinutes is int
          ? preparationTimeMinutes
          : 15,
      cookingTimeMinutes: cookingTimeMinutes is int ? cookingTimeMinutes : 30,
      servings: servings is int ? servings : 4,
      category: RecipeCategory.fromJson(_readMap(json['category'], 'category')),
      region: RecipeRegion.fromJson(_readMap(json['region'], 'region')),
      culturalStory: CulturalStory.fromJson(
        _readMap(json['culturalStory'], 'culturalStory'),
      ),
      ingredients: _readList<Ingredient>(
        json['ingredients'],
        'ingredients',
        Ingredient.fromJson,
      ),
      steps: _readList<CookingStep>(
        json['steps'],
        'steps',
        CookingStep.fromJson,
      ),
      isFeatured: isFeatured == true,
      isPopular: isPopular == true,
      isRecent: isRecent == true,
    );
  }

  static Map<String, Object?> _readMap(Object? value, String field) {
    if (value is! Map<String, dynamic>) {
      throw FormatException('Recipe field "$field" must be an object.');
    }
    return Map<String, Object?>.from(value);
  }

  static List<T> _readList<T>(
    Object? value,
    String field,
    T Function(Map<String, Object?>) decode,
  ) {
    if (value is! List<Object?>) {
      throw FormatException('Recipe field "$field" must be a list.');
    }
    return value
        .map<T>((Object? item) {
          if (item is! Map<String, dynamic>) {
            throw FormatException(
              'Recipe field "$field" contains an invalid item.',
            );
          }
          return decode(Map<String, Object?>.from(item));
        })
        .toList(growable: false);
  }
}
