import 'package:material_ui/material_ui.dart';

import 'core/constants/app_strings.dart';
import 'features/onboarding/screens/startup_gate.dart';
import 'themes/app_theme.dart';

/// Root Coovika application widget.
///
/// Wires the Material 3 light/dark themes and starts the first-launch flow.
class CoovikaApp extends StatelessWidget {
  const CoovikaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppStrings.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.system,
      home: const StartupGate(),
    );
  }
}
