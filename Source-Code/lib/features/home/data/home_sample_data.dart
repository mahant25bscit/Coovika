import 'package:material_ui/material_ui.dart';

class HomeRecipe {
  const HomeRecipe({
    required this.name,
    required this.description,
    required this.price,
    required this.rating,
    required this.category,
    required this.region,
    required this.icon,
    this.isFeatured = false,
    this.isPopular = false,
    this.isRecent = false,
  });

  final String name;
  final String description;
  final String price;
  final String rating;
  final String category;
  final String region;
  final IconData icon;
  final bool isFeatured;
  final bool isPopular;
  final bool isRecent;
}

class HomeRegion {
  const HomeRegion({
    required this.name,
    required this.description,
    required this.icon,
  });

  final String name;
  final String description;
  final IconData icon;
}

abstract final class HomeSampleData {
  static const List<String> categories = <String>[
    'All',
    'Vegetarian',
    'Non-veg',
    'Breakfast',
    'Sweets',
  ];

  static const List<HomeRecipe> recipes = <HomeRecipe>[
    HomeRecipe(
      name: 'Chettinad Pepper Chicken',
      description:
          'Curry-leaf aroma, hand-ground pepper and slow-roasted spices.',
      price: '₹289',
      rating: '4.9',
      category: 'Non-veg',
      region: 'Chettinad',
      icon: Icons.soup_kitchen_outlined,
      isFeatured: true,
      isPopular: true,
    ),
    HomeRecipe(
      name: 'Kongunadu Mushroom Biryani',
      description: 'Seeraga samba rice layered with mushrooms and fresh herbs.',
      price: '₹249',
      rating: '4.8',
      category: 'Vegetarian',
      region: 'Kongunadu',
      icon: Icons.rice_bowl_outlined,
      isFeatured: true,
      isPopular: true,
    ),
    HomeRecipe(
      name: 'Madurai Kari Dosa',
      description: 'Crisp dosa topped with a peppery minced-meat masala.',
      price: '₹199',
      rating: '4.7',
      category: 'Non-veg',
      region: 'Madurai',
      icon: Icons.breakfast_dining_outlined,
      isPopular: true,
    ),
    HomeRecipe(
      name: 'Kumbakonam Degree Coffee',
      description:
          'Strong filter coffee finished with a smooth layer of froth.',
      price: '₹69',
      rating: '4.8',
      category: 'Breakfast',
      region: 'Kumbakonam',
      icon: Icons.local_cafe_outlined,
      isPopular: true,
    ),
    HomeRecipe(
      name: 'Karaikudi Paal Paniyaram',
      description:
          'Soft rice-and-urad dumplings with a gently sweet coconut milk.',
      price: '₹139',
      rating: '4.8',
      category: 'Sweets',
      region: 'Chettinad',
      icon: Icons.bakery_dining_outlined,
      isRecent: true,
    ),
    HomeRecipe(
      name: 'Madurai Jigarthanda',
      description:
          'A cool local favourite with milk, almond gum and sarsaparilla.',
      price: '₹99',
      rating: '4.9',
      category: 'Sweets',
      region: 'Madurai',
      icon: Icons.icecream_outlined,
      isRecent: true,
    ),
    HomeRecipe(
      name: 'Malabar Vegetable Stew',
      description:
          'Seasonal vegetables simmered in coconut milk and whole spices.',
      price: '₹189',
      rating: '4.7',
      category: 'Vegetarian',
      region: 'Malabar',
      icon: Icons.eco_outlined,
      isRecent: true,
    ),
    HomeRecipe(
      name: 'Dindigul Seeraga Samba Biryani',
      description:
          'Fragrant short-grain rice with toasted spices and tender chicken.',
      price: '₹319',
      rating: '4.8',
      category: 'Non-veg',
      region: 'Dindigul',
      icon: Icons.rice_bowl_outlined,
      isRecent: true,
    ),
  ];

  static const List<HomeRegion> regions = <HomeRegion>[
    HomeRegion(
      name: 'Chettinad',
      description: 'Bold pepper and roasted masalas',
      icon: Icons.local_fire_department_outlined,
    ),
    HomeRegion(
      name: 'Kongunadu',
      description: 'Farm-fresh, earthy flavours',
      icon: Icons.grass_outlined,
    ),
    HomeRegion(
      name: 'Malabar',
      description: 'Coastal recipes and coconut',
      icon: Icons.water_outlined,
    ),
    HomeRegion(
      name: 'Madurai',
      description: 'Street-food favourites',
      icon: Icons.storefront_outlined,
    ),
  ];
}
