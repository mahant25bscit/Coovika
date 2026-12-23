import 'package:material_ui/material_ui.dart';

/// Type scale for Cookiva. Uses the platform's bundled fonts so no network
/// font download is ever required.
abstract final class AppTypography {
  static TextTheme textTheme(Brightness brightness) {
    final base = Typography.material2021(platform: TargetPlatform.android)
        .englishLike;
    final theme = brightness == Brightness.dark ? base.apply() : base;
    const display = TextStyle(
      fontWeight: FontWeight.w800,
      letterSpacing: -0.6,
      height: 1.12,
    );
    const headline = TextStyle(
      fontWeight: FontWeight.w800,
      letterSpacing: -0.3,
      height: 1.18,
    );
    const title = TextStyle(fontWeight: FontWeight.w700, height: 1.25);
    const body = TextStyle(fontWeight: FontWeight.w400, height: 1.45);
    const label = TextStyle(fontWeight: FontWeight.w600, height: 1.2);

    return theme.copyWith(
      displayLarge: theme.displayLarge?.merge(display).copyWith(fontSize: 48),
      displayMedium: theme.displayMedium?.merge(display).copyWith(fontSize: 40),
      displaySmall: theme.displaySmall?.merge(display).copyWith(fontSize: 34),
      headlineLarge: theme.headlineLarge?.merge(headline).copyWith(fontSize: 30),
      headlineMedium:
          theme.headlineMedium?.merge(headline).copyWith(fontSize: 26),
      headlineSmall: theme.headlineSmall?.merge(headline).copyWith(fontSize: 22),
      titleLarge: theme.titleLarge?.merge(title).copyWith(fontSize: 20),
      titleMedium: theme.titleMedium?.merge(title).copyWith(fontSize: 16),
      titleSmall: theme.titleSmall?.merge(title).copyWith(fontSize: 14),
      bodyLarge: theme.bodyLarge?.merge(body).copyWith(fontSize: 16),
      bodyMedium: theme.bodyMedium?.merge(body).copyWith(fontSize: 14),
      bodySmall: theme.bodySmall?.merge(body).copyWith(fontSize: 12.5),
      labelLarge: theme.labelLarge?.merge(label).copyWith(fontSize: 14),
      labelMedium: theme.labelMedium?.merge(label).copyWith(fontSize: 12.5),
      labelSmall: theme.labelSmall?.merge(label).copyWith(fontSize: 11.5),
    );
  }
}
