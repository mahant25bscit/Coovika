/// Named route registry for Coovika.
///
/// The initial shell uses an indexed bottom navigation, while detail and
/// flow screens (dish details, checkout, orders, etc.) will be pushed via
/// these names as the app grows.
abstract final class AppRoutes {
  static const String home = '/';
  static const String explore = '/explore';
  static const String saved = '/saved';
  static const String menu = '/menu';
  static const String cart = '/cart';
  static const String profile = '/profile';

  static const String dishDetails = '/dish-details';
  static const String checkout = '/checkout';
  static const String orderSuccess = '/order-success';
  static const String orders = '/orders';
  static const String orderDetails = '/order-details';
  static const String favorites = '/favorites';
  static const String addresses = '/addresses';
  static const String settings = '/settings';
}
