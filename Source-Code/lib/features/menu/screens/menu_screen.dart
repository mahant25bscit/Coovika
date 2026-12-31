import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_strings.dart';
import '../../../shared/widgets/feature_placeholder.dart';

/// Menu / browse tab. Categories, search and the dish list arrive in later
/// prompts; this is the scaffolded destination in the shell.
class MenuScreen extends StatelessWidget {
  const MenuScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.menuTitle)),
      body: const FeaturePlaceholder(
        icon: Icons.restaurant_outlined,
        title: AppStrings.menuPlaceholderTitle,
        subtitle: AppStrings.menuPlaceholderSubtitle,
      ),
    );
  }
}
