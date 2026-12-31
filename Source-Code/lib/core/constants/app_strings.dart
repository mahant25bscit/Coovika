/// Centralised user-facing copy for Coovika.
///
/// Keeping strings here makes later localisation and copy updates easier.
abstract final class AppStrings {
  // Brand.
  static const String appName = 'Coovika';
  static const String appTagline = 'Your neighbourhood food companion';

  // Bottom navigation.
  static const String navHome = 'Home';
  static const String navMenu = 'Menu';
  static const String navCart = 'Cart';
  static const String navProfile = 'Profile';

  // Home.
  static const String homeHeroTitle = 'Craving something delicious?';
  static const String homeHeroSubtitle =
      'Discover menus from kitchens around you and order in just a few taps.';
  static const String homeBrowseCta = 'Browse menu';
  static const String highlightFast = 'Fast delivery';
  static const String highlightRated = 'Top rated';
  static const String highlightPay = 'Easy payment';

  // Shared component states.
  static const String componentErrorTitle = 'Something went wrong';
  static const String componentRetry = 'Retry';

  // Menu.
  static const String menuTitle = 'Menu';
  static const String menuPlaceholderTitle = 'Menu is taking shape';
  static const String menuPlaceholderSubtitle =
      'Categories, dishes and search will be added here in the next steps.';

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
