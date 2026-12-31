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
  static const String homeHeroTitle = 'Craving something delicious?';
  static const String homeHeroSubtitle =
      'Discover menus from kitchens around you and order in just a few taps.';
  static const String homeExploreCta = 'Explore dishes';
  static const String highlightFast = 'Fast delivery';
  static const String highlightRated = 'Top rated';
  static const String highlightPay = 'Easy payment';

  // Shared component states.
  static const String componentErrorTitle = 'Something went wrong';
  static const String componentRetry = 'Retry';

  // Explore.
  static const String exploreTitle = 'Explore';
  static const String explorePlaceholderTitle = 'Explore is taking shape';
  static const String explorePlaceholderSubtitle =
      'Categories, dishes and search will be added here in the next steps.';

  // Saved.
  static const String savedTitle = 'Saved';
  static const String savedPlaceholderTitle =
      'Your saved dishes will live here';
  static const String savedPlaceholderSubtitle =
      'Save dishes you love and find them here whenever you are ready.';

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
