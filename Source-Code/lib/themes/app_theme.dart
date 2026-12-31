import 'package:material_ui/material_ui.dart';

import '../core/constants/app_constants.dart';
import 'app_colors.dart';

/// Builds the Material 3 light and dark themes for Coovika.
abstract final class AppTheme {
  static ThemeData get light => _build(Brightness.light);

  static ThemeData get dark => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final bool isLight = brightness == Brightness.light;
    final ColorScheme generatedScheme = ColorScheme.fromSeed(
      seedColor: AppColors.brandSeed,
      brightness: brightness,
    );
    final ColorScheme colorScheme = generatedScheme.copyWith(
      primary: isLight ? AppColors.terracotta : AppColors.terracottaDark,
      onPrimary: isLight ? Colors.white : const Color(0xFF5F160F),
      primaryContainer: isLight
          ? AppColors.terracottaLight
          : const Color(0xFF78352B),
      onPrimaryContainer: isLight
          ? const Color(0xFF3D0A05)
          : const Color(0xFFFFDAD2),
      secondary: isLight ? AppColors.leaf : AppColors.leafDark,
      onSecondary: isLight ? Colors.white : const Color(0xFF26391C),
      secondaryContainer: isLight
          ? AppColors.leafLight
          : const Color(0xFF394D2D),
      onSecondaryContainer: isLight
          ? const Color(0xFF111F0C)
          : const Color(0xFFD5E9C5),
      tertiary: isLight ? AppColors.turmeric : AppColors.turmericDark,
      onTertiary: isLight ? Colors.white : const Color(0xFF422C00),
      tertiaryContainer: isLight
          ? AppColors.turmericLight
          : const Color(0xFF604500),
      onTertiaryContainer: isLight
          ? const Color(0xFF2F1B00)
          : const Color(0xFFFFE2A8),
      surface: isLight ? AppColors.lightSurface : AppColors.darkSurface,
      onSurface: isLight ? const Color(0xFF211A15) : const Color(0xFFF0E5D9),
      surfaceContainerHighest: isLight
          ? AppColors.lightSurfaceVariant
          : AppColors.darkSurfaceVariant,
      outline: isLight ? const Color(0xFF82756C) : const Color(0xFF998B7F),
      outlineVariant: isLight
          ? const Color(0xFFD5C8BB)
          : const Color(0xFF514840),
    );
    final TextTheme baseTextTheme = isLight
        ? Typography.material2021().black
        : Typography.material2021().white;
    final TextTheme textTheme = baseTextTheme
        .apply(
          fontFamily: 'Roboto',
          bodyColor: colorScheme.onSurface,
          displayColor: colorScheme.onSurface,
        )
        .copyWith(
          headlineLarge: baseTextTheme.headlineLarge?.copyWith(
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
          ),
          headlineMedium: baseTextTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
          ),
          headlineSmall: baseTextTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w800,
          ),
          titleLarge: baseTextTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w700,
          ),
          titleMedium: baseTextTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
          labelLarge: baseTextTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      textTheme: textTheme,
      scaffoldBackgroundColor: isLight
          ? AppColors.lightBackground
          : AppColors.darkBackground,
      visualDensity: VisualDensity.adaptivePlatformDensity,
      appBarTheme: AppBarTheme(
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 1,
        backgroundColor: isLight
            ? AppColors.lightBackground
            : AppColors.darkBackground,
        foregroundColor: colorScheme.onSurface,
        titleTextStyle: textTheme.titleLarge,
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: AppConstants.navBarHeight,
        elevation: 0,
        backgroundColor: colorScheme.surface,
        indicatorColor: colorScheme.primaryContainer,
        indicatorShape: const StadiumBorder(),
        labelTextStyle: WidgetStatePropertyAll<TextStyle?>(
          textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w700),
        ),
      ),
      cardTheme: CardThemeData(
        color: colorScheme.surface,
        elevation: 0,
        margin: const EdgeInsets.symmetric(vertical: AppConstants.spacingXs),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppConstants.radiusLarge),
          side: BorderSide(color: colorScheme.outlineVariant),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colorScheme.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppConstants.spacingMd,
          vertical: AppConstants.spacingMd,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppConstants.radiusMedium),
          borderSide: BorderSide(color: colorScheme.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppConstants.radiusMedium),
          borderSide: BorderSide(color: colorScheme.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppConstants.radiusMedium),
          borderSide: BorderSide(color: colorScheme.primary, width: 2),
        ),
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppConstants.radiusPill),
        ),
        side: BorderSide(color: colorScheme.outlineVariant),
        selectedColor: colorScheme.secondaryContainer,
        labelStyle: textTheme.labelLarge,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(AppConstants.buttonHeight),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppConstants.radiusMedium),
          ),
          textStyle: textTheme.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(AppConstants.buttonHeight),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppConstants.radiusMedium),
          ),
          side: BorderSide(color: colorScheme.outline),
          textStyle: textTheme.labelLarge,
        ),
      ),
      dividerTheme: DividerThemeData(
        color: colorScheme.outlineVariant,
        thickness: AppConstants.borderWidth,
        space: AppConstants.spacingMd,
      ),
    );
  }
}
