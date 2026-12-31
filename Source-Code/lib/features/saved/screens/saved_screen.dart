import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_strings.dart';
import '../../../shared/widgets/feature_placeholder.dart';

/// Saved tab for dishes the user wants to revisit.
class SavedScreen extends StatelessWidget {
  const SavedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.savedTitle)),
      body: const FeaturePlaceholder(
        icon: Icons.bookmark_outline,
        title: AppStrings.savedPlaceholderTitle,
        subtitle: AppStrings.savedPlaceholderSubtitle,
      ),
    );
  }
}
