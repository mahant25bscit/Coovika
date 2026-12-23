/// Application-wide constants for Cookiva.
abstract final class AppConstants {
  static const String appName = 'Cookiva';
  static const String appVersion = '1.0.0';
  static const String buildNumber = '1';
  static const String appTagline = 'Recipes. Roots. Stories.';

  static const String appDescription =
      'Cookiva is an offline-first culture and heritage companion for exploring '
      'traditional recipes, the regions they come from and the food traditions '
      'that keep them alive.';

  static const String sampleDataNotice =
      'The recipes in Cookiva are a small, curated sample collection created '
      'for this app to illustrate India\'s diverse culinary heritage. They are '
      'not an exhaustive record, and regional traditions vary between '
      'households and communities.';

  static const String offlineNotice =
      'Cookiva works completely offline. Every recipe, image and category is '
      'bundled inside the app. The app requests no internet permission, '
      'contains no analytics or trackers and collects no personal data. Your '
      'favourites and appearance choice stay on your device.';

  static const String culturalRespectNotice =
      'Food is culture. Please treat every recipe as an invitation to learn, '
      'with respect for the communities and home cooks who keep these '
      'traditions alive.';

  static const Duration splashDuration = Duration(milliseconds: 1800);
  static const Duration shortAnimation = Duration(milliseconds: 220);
  static const double maxContentWidth = 1120;
}
