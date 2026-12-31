import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_strings.dart';
import '../../../shared/widgets/feature_placeholder.dart';

/// Explore tab. Categories, search and dish listings arrive in later prompts.
class ExploreScreen extends StatelessWidget {
  const ExploreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.exploreTitle)),
      body: const FeaturePlaceholder(
        icon: Icons.explore_outlined,
        title: AppStrings.explorePlaceholderTitle,
        subtitle: AppStrings.explorePlaceholderSubtitle,
      ),
    );
  }
}
