import 'package:shared_preferences/shared_preferences.dart';

/// Reads and stores first-launch onboarding completion locally.
abstract final class OnboardingPreferences {
  static const String completionKey = 'onboarding_completed';

  static Future<bool> hasCompleted() async {
    final SharedPreferences preferences = await SharedPreferences.getInstance();
    return preferences.getBool(completionKey) ?? false;
  }

  static Future<void> markCompleted() async {
    final SharedPreferences preferences = await SharedPreferences.getInstance();
    final bool saved = await preferences.setBool(completionKey, true);
    if (!saved) {
      throw StateError('Could not persist onboarding completion.');
    }
  }
}
