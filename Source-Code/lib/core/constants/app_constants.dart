/// App-wide layout and behaviour constants for Coovika.
abstract final class AppConstants {
  static const String appVersion = '1.0.0';

  // Spacing scale (8-point based).
  static const double spacingXs = 4;
  static const double spacingSm = 8;
  static const double spacingMd = 16;
  static const double spacingLg = 24;
  static const double spacingXl = 32;
  static const double spacing2Xl = 40;

  // Corner radii.
  static const double radiusSmall = 10;
  static const double radiusMedium = 14;
  static const double radiusLarge = 20;
  static const double radiusXLarge = 28;
  static const double radiusPill = 999;

  // Components.
  static const double buttonHeight = 52;
  static const double navBarHeight = 72;
  static const double borderWidth = 1;

  // First-launch flow.
  static const Duration splashDuration = Duration(milliseconds: 900);
  static const int onboardingPageCount = 3;
}
