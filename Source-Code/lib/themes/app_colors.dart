import 'package:material_ui/material_ui.dart';

/// Brand and semantic colors for Coovika.
///
/// The full Material 3 [ColorScheme] is generated from [brandSeed]; these
/// constants are only for spots that need a fixed brand or semantic color.
abstract final class AppColors {
  /// Terracotta is the primary brand color across both color schemes.
  static const Color brandSeed = Color(0xFF9C4435);

  static const Color terracotta = Color(0xFF9C4435);
  static const Color terracottaLight = Color(0xFFF3D8D1);
  static const Color terracottaDark = Color(0xFFFFB4A5);

  static const Color leaf = Color(0xFF526B43);
  static const Color leafLight = Color(0xFFDCE8D1);
  static const Color leafDark = Color(0xFFB9D29F);

  static const Color turmeric = Color(0xFF9A6414);
  static const Color turmericLight = Color(0xFFF3E2BD);
  static const Color turmericDark = Color(0xFFF3C979);

  /// Semantic green for success, "open" and vegetarian indicators.
  static const Color fresh = Color(0xFF2F9E44);

  static const Color lightBackground = Color(0xFFFFF9F1);
  static const Color lightSurface = Color(0xFFFFFCF7);
  static const Color lightSurfaceVariant = Color(0xFFF2E8DC);
  static const Color darkBackground = Color(0xFF1D1915);
  static const Color darkSurface = Color(0xFF25201B);
  static const Color darkSurfaceVariant = Color(0xFF403832);
}
