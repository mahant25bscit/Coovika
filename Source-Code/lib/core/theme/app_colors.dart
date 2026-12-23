import 'package:material_ui/material_ui.dart';

/// Cookiva's warm heritage palette and Material 3 colour schemes.
abstract final class AppColors {
  // Brand tokens (from the Cookiva design brief).
  static const Color warmCream = Color(0xFFFAF6F0);
  static const Color warmCreamDark = Color(0xFF1A1512);
  static const Color terracotta = Color(0xFFC65D3B);
  static const Color terracottaDeep = Color(0xFF9C4224);
  static const Color earthyBrown = Color(0xFF5D4037);
  static const Color herbGreen = Color(0xFF4E6E58);
  static const Color saffron = Color(0xFFE0A443);
  static const Color cardWhite = Color(0xFFFFFCF8);

  // Supporting neutrals for light theme.
  static const Color _lightOnSurface = Color(0xFF2B211C);
  static const Color _lightOnSurfaceVariant = Color(0xFF6B5B52);
  static const Color _lightOutline = Color(0xFF8C7A70);
  static const Color _lightOutlineVariant = Color(0xFFE7DACE);

  // Supporting neutrals for dark theme.
  static const Color _darkOnSurface = Color(0xFFF4EAE2);
  static const Color _darkOnSurfaceVariant = Color(0xFFCDBCB0);
  static const Color _darkOutline = Color(0xFF9C8B80);
  static const Color _darkOutlineVariant = Color(0xFF4A3D36);

  static const ColorScheme lightScheme = ColorScheme(
    brightness: Brightness.light,
    primary: terracotta,
    onPrimary: Color(0xFFFFFFFF),
    primaryContainer: Color(0xFFFBE1D5),
    onPrimaryContainer: Color(0xFF4A1C0C),
    secondary: earthyBrown,
    onSecondary: Color(0xFFFFFFFF),
    secondaryContainer: Color(0xFFF0E1D8),
    onSecondaryContainer: Color(0xFF2F1C15),
    tertiary: herbGreen,
    onTertiary: Color(0xFFFFFFFF),
    tertiaryContainer: Color(0xFFD8E8DB),
    onTertiaryContainer: Color(0xFF1D3324),
    error: Color(0xFFB3261E),
    onError: Color(0xFFFFFFFF),
    errorContainer: Color(0xFFF9DEDC),
    onErrorContainer: Color(0xFF410E0B),
    surface: cardWhite,
    onSurface: _lightOnSurface,
    surfaceContainerLowest: Color(0xFFFFFFFF),
    surfaceContainerLow: Color(0xFFF7EFE6),
    surfaceContainer: Color(0xFFF2E8DC),
    surfaceContainerHigh: Color(0xFFEDE1D4),
    surfaceContainerHighest: Color(0xFFE7DACD),
    onSurfaceVariant: _lightOnSurfaceVariant,
    outline: _lightOutline,
    outlineVariant: _lightOutlineVariant,
    shadow: Color(0xFF000000),
    scrim: Color(0xFF000000),
    inverseSurface: Color(0xFF342A24),
    onInverseSurface: Color(0xFFFAF0E8),
    inversePrimary: Color(0xFFF5B39A),
    surfaceTint: terracotta,
  );

  static const ColorScheme darkScheme = ColorScheme(
    brightness: Brightness.dark,
    primary: Color(0xFFF09474),
    onPrimary: Color(0xFF4A1A0A),
    primaryContainer: Color(0xFF70341F),
    onPrimaryContainer: Color(0xFFFFDACC),
    secondary: Color(0xFFD9BAA9),
    onSecondary: Color(0xFF3C251D),
    secondaryContainer: Color(0xFF4F3B33),
    onSecondaryContainer: Color(0xFFF4DED4),
    tertiary: Color(0xFF9AC2A5),
    onTertiary: Color(0xFF17311F),
    tertiaryContainer: Color(0xFF344F3C),
    onTertiaryContainer: Color(0xFFCDE9D3),
    error: Color(0xFFF2B8B5),
    onError: Color(0xFF601410),
    errorContainer: Color(0xFF8C1D18),
    onErrorContainer: Color(0xFFF9DEDC),
    surface: Color(0xFF211B18),
    onSurface: _darkOnSurface,
    surfaceContainerLowest: Color(0xFF171210),
    surfaceContainerLow: Color(0xFF251F1B),
    surfaceContainer: Color(0xFF2B231F),
    surfaceContainerHigh: Color(0xFF342B26),
    surfaceContainerHighest: Color(0xFF3F342E),
    onSurfaceVariant: _darkOnSurfaceVariant,
    outline: _darkOutline,
    outlineVariant: _darkOutlineVariant,
    shadow: Color(0xFF000000),
    scrim: Color(0xFF000000),
    inverseSurface: Color(0xFFF4EAE2),
    onInverseSurface: Color(0xFF342A24),
    inversePrimary: Color(0xFFA34527),
    surfaceTint: Color(0xFFF09474),
  );

  static ColorScheme schemeFor(Brightness brightness) =>
      brightness == Brightness.dark ? darkScheme : lightScheme;
}
