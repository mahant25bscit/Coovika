import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_strings.dart';
import '../../../shared/widgets/feature_placeholder.dart';

/// Profile tab. Account, addresses, orders and preferences arrive later.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.profileTitle)),
      body: const FeaturePlaceholder(
        icon: Icons.person_outline,
        title: AppStrings.profilePlaceholderTitle,
        subtitle: AppStrings.profilePlaceholderSubtitle,
      ),
    );
  }
}
