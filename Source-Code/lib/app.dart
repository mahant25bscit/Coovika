import 'package:material_ui/material_ui.dart';

import 'core/constants/app_constants.dart';
import 'core/theme/app_theme.dart';
import 'features/splash/splash_screen.dart';
import 'services/cookiva_scope.dart';
import 'services/cookiva_state.dart';

/// Root widget for Cookiva: wires state, light/dark themes and the splash
/// entry point.
class CookivaApp extends StatelessWidget {
  const CookivaApp({
    super.key,
    required this.state,
    this.splashDuration = AppConstants.splashDuration,
  });

  final CookivaState state;
  final Duration splashDuration;

  @override
  Widget build(BuildContext context) {
    return CookivaScope(
      state: state,
      child: Builder(
        builder: (context) {
          final currentState = CookivaScope.of(context);
          return MaterialApp(
            title: AppConstants.appName,
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: currentState.themeMode,
            themeAnimationDuration: const Duration(milliseconds: 250),
            home: SplashScreen(duration: splashDuration),
          );
        },
      ),
    );
  }
}
