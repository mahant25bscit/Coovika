import '../../models/recipe_category.dart';

/// Curated category catalogue bundled with Cookiva.
abstract final class SampleCategories {
  static const String breakfast = 'breakfast';
  static const String lunch = 'lunch';
  static const String dinner = 'dinner';
  static const String snacks = 'snacks';
  static const String sweets = 'sweets';
  static const String festival = 'festival';
  static const String vegetarian = 'vegetarian';
  static const String nonVegetarian = 'non_vegetarian';
  static const String regional = 'regional';

  /// Dietary category ids are matched against [Recipe.isVegetarian] rather
  /// than a single primary course.
  static const Set<String> dietaryCategoryIds = <String>{
    vegetarian,
    nonVegetarian,
  };

  static const List<RecipeCategory> all = <RecipeCategory>[
    RecipeCategory(
      id: breakfast,
      name: 'Breakfast',
      description:
          'Gentle starts: dosas, idlis, poha and other morning favourites from across India.',
      image: 'assets/images/recipes/masala_dosa.png',
      iconKey: 'breakfast',
      sortOrder: 0,
    ),
    RecipeCategory(
      id: lunch,
      name: 'Lunch',
      description:
          'Wholesome midday plates, from thalis and rice bowls to regional curries.',
      image: 'assets/images/recipes/dal_baati_churma.png',
      iconKey: 'lunch',
      sortOrder: 1,
    ),
    RecipeCategory(
      id: dinner,
      name: 'Dinner',
      description:
          'Comforting evening meals — slow-simmered curries, stews and breads.',
      image: 'assets/images/recipes/butter_chicken.png',
      iconKey: 'dinner',
      sortOrder: 2,
    ),
    RecipeCategory(
      id: snacks,
      name: 'Snacks',
      description:
          'Tea-time bites and street-style treats — crisp, tangy and made for sharing.',
      image: 'assets/images/recipes/khaman_dhokla.png',
      iconKey: 'snacks',
      sortOrder: 3,
    ),
    RecipeCategory(
      id: sweets,
      name: 'Traditional Sweets',
      description:
          'Festive mithai and puddings made with milk, ghee, jaggery and care.',
      image: 'assets/images/recipes/gulab_jamun.png',
      iconKey: 'sweets',
      sortOrder: 4,
    ),
    RecipeCategory(
      id: festival,
      name: 'Festival Foods',
      description:
          'Recipes tied to celebrations, offerings and seasonal gatherings.',
      image: 'assets/images/recipes/ukadiche_modak.png',
      iconKey: 'festival',
      sortOrder: 5,
    ),
    RecipeCategory(
      id: vegetarian,
      name: 'Vegetarian',
      description:
          'Meat-free dishes celebrating vegetables, lentils, grains and dairy.',
      image: 'assets/images/recipes/palak_paneer.png',
      iconKey: 'vegetarian',
      sortOrder: 6,
    ),
    RecipeCategory(
      id: nonVegetarian,
      name: 'Non-Vegetarian',
      description:
          'Chicken, fish and meat specialities from India\'s coastal and inland kitchens.',
      image: 'assets/images/recipes/chicken_chettinad.png',
      iconKey: 'non_vegetarian',
      sortOrder: 7,
    ),
    RecipeCategory(
      id: regional,
      name: 'Regional Specialties',
      description:
          'Signature dishes that carry the distinct taste of a place.',
      image: 'assets/images/recipes/litti_chokha.png',
      iconKey: 'regional',
      sortOrder: 8,
    ),
  ];

  static final Map<String, RecipeCategory> _byId = <String, RecipeCategory>{
    for (final category in all) category.id: category,
  };

  static RecipeCategory? byId(String id) => _byId[id];

  static bool isKnown(String id) => _byId.containsKey(id);

  /// Display label for a category id. Falls back to a title-cased id.
  static String labelFor(String id) {
    final category = _byId[id];
    if (category != null) return category.name;
    return id
        .split('_')
        .map((part) => part.isEmpty
            ? part
            : '${part[0].toUpperCase()}${part.substring(1)}')
        .join(' ');
  }
}
