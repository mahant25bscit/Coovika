/// Centralised user-facing copy for Coovika.
///
/// Keeping strings here makes later localisation and copy updates easier.
abstract final class AppStrings {
  // Brand.
  static const String appName = 'Coovika';
  static const String appTagline = 'Your neighbourhood food companion';
  static const String splashTagline =
      'A heritage of flavour, shared at every table';

  // Onboarding.
  static const String onboardingSkip = 'Skip';
  static const String onboardingNext = 'Next';
  static const String onboardingFinish = 'Start exploring';
  static const String onboardingSaveError =
      'We could not save your choice. Please try again.';
  static const String onboardingPageOneTitle = 'Recipes with roots';
  static const String onboardingPageOneBody =
      'Discover traditional dishes shaped by generations of home cooks.';
  static const String onboardingPageTwoTitle = 'Every dish has a story';
  static const String onboardingPageTwoBody =
      'Explore the ingredients, rituals and regional traditions behind every plate.';
  static const String onboardingPageThreeTitle = 'A heritage worth sharing';
  static const String onboardingPageThreeBody =
      'Find comforting flavours, celebrate food culture and bring everyone to the table.';

  // Bottom navigation.
  static const String navHome = 'Home';
  static const String navExplore = 'Explore';
  static const String navSaved = 'Saved';
  static const String navProfile = 'Profile';

  // Home.
  static const String homeWelcomeTitle = 'Vanakkam!';
  static const String homeWelcomeSubtitle =
      'Discover South India through its recipes and food stories.';
  static const String homeSearchHint = 'Search dishes, ingredients, regions';
  static const String homeExploreTooltip = 'Explore recipes';
  static const String homeFeaturedTitle = 'Featured recipes';
  static const String homePopularCategoriesTitle = 'Popular categories';
  static const String homePopularRecipesTitle = 'Popular recipes';
  static const String homeRegionalDiscoveryTitle = 'Discover by region';
  static const String homeRecentlyAddedTitle = 'Recently added';
  static const String homeSeeAll = 'See all';
  static const String homeCategoryAll = 'All';
  static const String homeNoRecipesTitle = 'No recipes found';
  static const String homeNoRecipesSubtitle =
      'Try another dish, ingredient or category.';
  static const String homeEmptyTitle = 'Recipes are on their way';
  static const String homeEmptySubtitle =
      'There are no saved recipes on this device yet.';
  static const String homeLoading = 'Loading your recipes';
  static const String homeExploreCta = 'Explore recipes';
  static const String recipeCardSave = 'Save recipe';
  static const String recipeCardUnsave = 'Remove from saved';
  static const String recipeCollectionList = 'List';
  static const String recipeCollectionGrid = 'Grid';
  static const String recipeCookingTimeUnit = 'min';

  // Shared component states.
  static const String componentErrorTitle = 'Something went wrong';
  static const String componentRetry = 'Retry';

  // Explore.
  static const String exploreTitle = 'Explore';
  static const String exploreSearchHint =
      'Search recipes, regions, ingredients';
  static const String exploreLoading = 'Loading recipes from this device';
  static const String exploreEmptyTitle = 'No recipes available';
  static const String exploreEmptySubtitle =
      'Recipes stored on this device will appear here.';
  static const String exploreNoResultsTitle = 'No matching recipes';
  static const String exploreNoResultsSubtitle =
      'Try another name, ingredient, region or category.';
  static const String exploreClearFilters = 'Clear all';
  static const String exploreSortLabel = 'Sort';
  static const String exploreSortRecommended = 'Recommended';
  static const String exploreSortName = 'Name';
  static const String exploreSortCookingTime = 'Cooking time';
  static const String exploreSortRating = 'Rating';
  static const String exploreRegionAll = 'All regions';
  static const String exploreQuickFilter = '30 min or less';
  static const String exploreCollectionsTitle = 'Collections';
  static const String exploreCollectionAll = 'All recipes';
  static const String exploreCollectionFeatured = 'Featured';
  static const String exploreCollectionPopular = 'Popular';
  static const String exploreCollectionRecent = 'Recently added';
  static const String exploreCategoriesTitle = 'Categories';
  static const String exploreRegionsTitle = 'Regions';
  static const String exploreRecentSearches = 'Recent searches';
  static const String exploreClearRecentSearches = 'Clear';
  static const String exploreSearchClear = 'Clear search';

  // Recipe details and cooking.
  static const String recipeDetailsTitle = 'Recipe details';
  static const String recipePreparationTime = 'Prep';
  static const String recipeCookTime = 'Cook';
  static const String recipeServings = 'Servings';
  static const String recipeIngredients = 'Ingredients';
  static const String recipeInstructions = 'Instructions';
  static const String recipeCulturalBackground = 'Cultural background';
  static const String recipeSampleStoryNotice =
      'Sample story for illustration only. Verify cultural details with trusted local sources before publishing.';
  static const String recipeCookingMode = 'Start cooking';
  static const String recipeCookingModeExit = 'Exit cooking mode';
  static const String recipeStepPrevious = 'Previous';
  static const String recipeStepNext = 'Next step';
  static const String recipeCookingComplete = 'Finish';
  static const String recipeCookingModeLabel = 'Cooking mode';
  static const String recipeQuantityScalingNote =
      'Numeric quantities adjust with servings; descriptive amounts stay unchanged.';

  // Saved.
  static const String savedTitle = 'Saved';
  static const String savedPlaceholderTitle =
      'Your saved dishes will live here';
  static const String savedPlaceholderSubtitle =
      'Save dishes you love and find them here whenever you are ready.';
  static const String savedLoading = 'Loading saved recipes';
  static const String savedEmptyTitle = 'No saved recipes yet';
  static const String savedEmptySubtitle =
      'Tap the bookmark on a recipe to keep it close.';

  // Cart.
  static const String cartTitle = 'Cart';
  static const String cartEmptyTitle = 'Your cart is empty';
  static const String cartEmptySubtitle =
      'Add dishes from the menu and they will appear here ready to checkout.';

  // Profile.
  static const String profileTitle = 'Profile';
  static const String profilePlaceholderTitle = 'Welcome to Coovika';
  static const String profilePlaceholderSubtitle =
      'Sign-in, saved addresses, order history and preferences will live here.';
}
