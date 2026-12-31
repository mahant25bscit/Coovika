import '../model/cooking_step.dart';
import '../model/cultural_story.dart';
import '../model/ingredient.dart';
import '../model/recipe.dart';
import '../model/recipe_category.dart';
import '../model/recipe_region.dart';

abstract final class RecipeSeedData {
  static const RecipeCategory vegetarian = RecipeCategory(
    id: 'vegetarian',
    name: 'Vegetarian',
    description: 'Plant-forward regional dishes',
  );
  static const RecipeCategory nonVegetarian = RecipeCategory(
    id: 'non-veg',
    name: 'Non-veg',
    description: 'Traditional meat and seafood recipes',
  );
  static const RecipeCategory breakfast = RecipeCategory(
    id: 'breakfast',
    name: 'Breakfast',
    description: 'Morning favourites and tiffin',
  );
  static const RecipeCategory sweets = RecipeCategory(
    id: 'sweets',
    name: 'Sweets',
    description: 'Desserts and celebratory treats',
  );

  static const RecipeRegion chettinad = RecipeRegion(
    id: 'chettinad',
    name: 'Chettinad',
    state: 'Tamil Nadu',
    description: 'Bold pepper and roasted masalas',
  );
  static const RecipeRegion kongunadu = RecipeRegion(
    id: 'kongunadu',
    name: 'Kongunadu',
    state: 'Tamil Nadu',
    description: 'Farm-fresh, earthy flavours',
  );
  static const RecipeRegion madurai = RecipeRegion(
    id: 'madurai',
    name: 'Madurai',
    state: 'Tamil Nadu',
    description: 'Street-food favourites',
  );
  static const RecipeRegion kumbakonam = RecipeRegion(
    id: 'kumbakonam',
    name: 'Kumbakonam',
    state: 'Tamil Nadu',
    description: 'Filter coffee and temple-town tiffin',
  );
  static const RecipeRegion malabar = RecipeRegion(
    id: 'malabar',
    name: 'Malabar',
    state: 'Kerala',
    description: 'Coastal recipes and coconut',
  );
  static const RecipeRegion dindigul = RecipeRegion(
    id: 'dindigul',
    name: 'Dindigul',
    state: 'Tamil Nadu',
    description: 'Fragrant seeraga samba biryani',
  );

  static const List<Recipe> recipes = <Recipe>[
    Recipe(
      id: 'chettinad-pepper-chicken',
      name: 'Chettinad Pepper Chicken',
      description:
          'Curry-leaf aroma, hand-ground pepper and slow-roasted spices.',
      priceRupees: 289,
      rating: 4.9,
      cookingTimeMinutes: 35,
      category: nonVegetarian,
      region: chettinad,
      culturalStory: CulturalStory(
        title: 'A Chettinad kitchen classic',
        narrative: 'Chettinad cooking is known for freshly roasted spices, local pepper and generous curry leaves.',
        tradition:
            'Roast whole spices just before grinding for a deeper aroma.',
      ),
      ingredients: <Ingredient>[
        Ingredient(name: 'Chicken', quantity: '500 g'),
        Ingredient(name: 'Black pepper', quantity: '2 tsp'),
        Ingredient(name: 'Curry leaves', quantity: '2 sprigs'),
      ],
      steps: <CookingStep>[
        CookingStep(
          number: 1,
          instruction: 'Dry-roast the spices and grind them coarsely.',
          durationMinutes: 5,
        ),
        CookingStep(
          number: 2,
          instruction: 'Brown the chicken with onion, curry leaves and masala.',
          durationMinutes: 20,
        ),
        CookingStep(
          number: 3,
          instruction: 'Simmer until tender and finish with cracked pepper.',
          durationMinutes: 10,
        ),
      ],
      isFeatured: true,
      isPopular: true,
    ),
    Recipe(
      id: 'kongunadu-mushroom-biryani',
      name: 'Kongunadu Mushroom Biryani',
      description: 'Seeraga samba rice layered with mushrooms and fresh herbs.',
      priceRupees: 249,
      rating: 4.8,
      cookingTimeMinutes: 45,
      category: vegetarian,
      region: kongunadu,
      culturalStory: CulturalStory(
        title: 'From the Kongu region',
        narrative: 'Kongunadu home cooking often pairs local produce with aromatic small-grain rice.',
        tradition: 'Seeraga samba is prized for holding spice and fragrance in every grain.',
      ),
      ingredients: <Ingredient>[
        Ingredient(name: 'Seeraga samba rice', quantity: '1½ cups'),
        Ingredient(name: 'Mushrooms', quantity: '250 g'),
        Ingredient(name: 'Mint and coriander', quantity: '1 handful'),
      ],
      steps: <CookingStep>[
        CookingStep(
          number: 1,
          instruction: 'Rinse and soak the rice while preparing the masala.',
          durationMinutes: 20,
        ),
        CookingStep(
          number: 2,
          instruction: 'Cook mushrooms with whole spices, herbs and onion.',
          durationMinutes: 12,
        ),
        CookingStep(
          number: 3,
          instruction: 'Add rice and water, then cook covered until fluffy.',
          durationMinutes: 18,
        ),
      ],
      isFeatured: true,
      isPopular: true,
    ),
    Recipe(
      id: 'madurai-kari-dosa',
      name: 'Madurai Kari Dosa',
      description: 'Crisp dosa topped with a peppery minced-meat masala.',
      priceRupees: 199,
      rating: 4.7,
      cookingTimeMinutes: 35,
      category: nonVegetarian,
      region: madurai,
      culturalStory: CulturalStory(
        title: 'A Madurai night-market favourite',
        narrative: 'Kari dosa is a hearty street-side speciality, served hot from the griddle.',
        tradition:
            'The dosa is layered with spiced meat while its base stays crisp.',
      ),
      ingredients: <Ingredient>[
        Ingredient(name: 'Dosa batter', quantity: '2 cups'),
        Ingredient(name: 'Minced meat', quantity: '200 g'),
        Ingredient(name: 'Chilli and pepper', quantity: 'to taste'),
      ],
      steps: <CookingStep>[
        CookingStep(
          number: 1,
          instruction: 'Cook the minced meat with spices.',
        ),
        CookingStep(
          number: 2,
          instruction: 'Spread batter on a hot griddle and crisp the base.',
        ),
        CookingStep(
          number: 3,
          instruction: 'Top with meat masala, fold and serve immediately.',
        ),
      ],
      isPopular: true,
    ),
    Recipe(
      id: 'kumbakonam-degree-coffee',
      name: 'Kumbakonam Degree Coffee',
      description:
          'Strong filter coffee finished with a smooth layer of froth.',
      priceRupees: 69,
      rating: 4.8,
      cookingTimeMinutes: 10,
      category: breakfast,
      region: kumbakonam,
      culturalStory: CulturalStory(
        title: 'Coffee, Kumbakonam style',
        narrative: 'South Indian filter coffee is brewed slowly and traditionally poured between tumbler and dabarah.',
        tradition:
            'The high pour cools the coffee and builds its familiar froth.',
      ),
      ingredients: <Ingredient>[
        Ingredient(name: 'Filter coffee powder', quantity: '3 tbsp'),
        Ingredient(name: 'Hot water', quantity: '½ cup'),
        Ingredient(name: 'Milk', quantity: '¾ cup'),
      ],
      steps: <CookingStep>[
        CookingStep(
          number: 1,
          instruction: 'Brew the coffee powder in a traditional filter.',
          durationMinutes: 10,
        ),
        CookingStep(
          number: 2,
          instruction: 'Mix the decoction with hot milk and sweeten to taste.',
        ),
        CookingStep(
          number: 3,
          instruction: 'Pour between tumbler and dabarah to create froth.',
        ),
      ],
      isPopular: true,
    ),
    Recipe(
      id: 'karaikudi-paal-paniyaram',
      name: 'Karaikudi Paal Paniyaram',
      description:
          'Soft rice-and-urad dumplings with gently sweetened coconut milk.',
      priceRupees: 139,
      rating: 4.8,
      cookingTimeMinutes: 45,
      category: sweets,
      region: chettinad,
      culturalStory: CulturalStory(
        title: 'A Chettinad celebration sweet',
        narrative: 'Paal paniyaram is a soft, delicate treat often made for family gatherings.',
        tradition: 'The rice and urad batter is fermented before the dumplings are fried.',
      ),
      ingredients: <Ingredient>[
        Ingredient(name: 'Rice', quantity: '1 cup'),
        Ingredient(name: 'Urad dal', quantity: '¼ cup'),
        Ingredient(name: 'Coconut milk', quantity: '1 cup'),
      ],
      steps: <CookingStep>[
        CookingStep(
          number: 1,
          instruction: 'Soak, grind and ferment the rice and urad batter.',
          durationMinutes: 360,
        ),
        CookingStep(
          number: 2,
          instruction:
              'Fry small spoonfuls until pale gold and cooked through.',
        ),
        CookingStep(
          number: 3,
          instruction: 'Soak briefly in warm sweetened coconut milk.',
        ),
      ],
      isRecent: true,
    ),
    Recipe(
      id: 'madurai-jigarthanda',
      name: 'Madurai Jigarthanda',
      description:
          'A cool local favourite with milk, almond gum and sarsaparilla.',
      priceRupees: 99,
      rating: 4.9,
      cookingTimeMinutes: 20,
      category: sweets,
      region: madurai,
      culturalStory: CulturalStory(
        title: 'Madurai’s cooling summer drink',
        narrative: 'Jigarthanda brings together chilled milk, nannari syrup and a tender texture from almond gum.',
        tradition:
            'Serve it cold with a scoop of ice cream for the classic treat.',
      ),
      ingredients: <Ingredient>[
        Ingredient(name: 'Chilled milk', quantity: '1 cup'),
        Ingredient(name: 'Nannari syrup', quantity: '2 tbsp'),
        Ingredient(name: 'Soaked almond gum', quantity: '1 tbsp'),
      ],
      steps: <CookingStep>[
        CookingStep(
          number: 1,
          instruction: 'Soak almond gum until soft and translucent.',
          durationMinutes: 240,
        ),
        CookingStep(
          number: 2,
          instruction: 'Stir the syrup and almond gum into chilled milk.',
        ),
        CookingStep(
          number: 3,
          instruction: 'Top with ice cream and serve immediately.',
        ),
      ],
      isRecent: true,
    ),
    Recipe(
      id: 'malabar-vegetable-stew',
      name: 'Malabar Vegetable Stew',
      description:
          'Seasonal vegetables simmered in coconut milk and whole spices.',
      priceRupees: 189,
      rating: 4.7,
      cookingTimeMinutes: 35,
      category: vegetarian,
      region: malabar,
      culturalStory: CulturalStory(
        title: 'A gentle Malabar comfort dish',
        narrative: 'Coconut-rich stews are a familiar part of Kerala’s coastal food traditions.',
        tradition:
            'Whole spices perfume the coconut milk without overpowering it.',
      ),
      ingredients: <Ingredient>[
        Ingredient(name: 'Seasonal vegetables', quantity: '2 cups'),
        Ingredient(name: 'Coconut milk', quantity: '1 cup'),
        Ingredient(name: 'Cardamom and cinnamon', quantity: '2 each'),
      ],
      steps: <CookingStep>[
        CookingStep(
          number: 1,
          instruction: 'Soften the whole spices in a little coconut oil.',
        ),
        CookingStep(
          number: 2,
          instruction: 'Add vegetables and cook until just tender.',
          durationMinutes: 15,
        ),
        CookingStep(
          number: 3,
          instruction: 'Stir in coconut milk and warm gently without boiling.',
        ),
      ],
      isRecent: true,
    ),
    Recipe(
      id: 'dindigul-seeraga-samba-biryani',
      name: 'Dindigul Seeraga Samba Biryani',
      description:
          'Fragrant short-grain rice with toasted spices and tender chicken.',
      priceRupees: 319,
      rating: 4.8,
      cookingTimeMinutes: 65,
      category: nonVegetarian,
      region: dindigul,
      culturalStory: CulturalStory(
        title: 'Dindigul’s signature biryani',
        narrative: 'The region’s biryani is known for seeraga samba rice and a distinctive tangy spice base.',
        tradition:
            'Short-grain rice absorbs the masala while staying separate.',
      ),
      ingredients: <Ingredient>[
        Ingredient(name: 'Seeraga samba rice', quantity: '1½ cups'),
        Ingredient(name: 'Chicken', quantity: '400 g'),
        Ingredient(name: 'Curd and lemon', quantity: '½ cup and 1'),
      ],
      steps: <CookingStep>[
        CookingStep(
          number: 1,
          instruction: 'Marinate chicken with curd, lemon and ground spices.',
          durationMinutes: 30,
        ),
        CookingStep(
          number: 2,
          instruction: 'Brown onion and cook the chicken masala.',
          durationMinutes: 20,
        ),
        CookingStep(
          number: 3,
          instruction: 'Add rice and stock, then steam until fragrant.',
          durationMinutes: 20,
        ),
      ],
      isRecent: true,
    ),
  ];
}
