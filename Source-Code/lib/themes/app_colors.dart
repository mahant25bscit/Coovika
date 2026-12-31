import 'package:material_ui/material_ui.dart';

/// Brand and semantic colors for Coovika.
///
/// The full Material 3 [ColorScheme] is generated from [brandSeed]; these
/// constants are only for spots that need a fixed brand or semantic color.
abstract final class AppColors {
  /// Warm, appetizing seed used to generate the light and dark color schemes.
  static const Color brandSeed = Color(0xFFE8590C);

  /// Fresh green for success, "open" and vegetarian indicators.
  static const Color fresh = Color(0xFF2F9E44);

  /// Warm scaffold backgrounds that gently soften the generated surfaces.
  static const Color lightBackground = Color(0xFFFFFBF6);
  static const Color darkBackground = Color(0xFF17120D);
}
