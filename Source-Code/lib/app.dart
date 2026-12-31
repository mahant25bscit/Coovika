import 'package:material_ui/material_ui.dart';

import 'core/constants/app_strings.dart';
import 'features/shell/app_shell.dart';
import 'themes/app_theme.dart';

/// Root Coovika application widget.
///
/// Wires the Material 3 light/dark themes and mounts the indexed
/// [AppShell] as the home.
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
      home: const AppShell(),
    );
  }
}
