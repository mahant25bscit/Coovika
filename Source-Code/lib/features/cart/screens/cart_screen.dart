import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_strings.dart';
import '../../../shared/widgets/feature_placeholder.dart';

/// Cart tab. Cart line items, totals and checkout arrive in later prompts.
class CartScreen extends StatelessWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.cartTitle)),
      body: const FeaturePlaceholder(
        icon: Icons.shopping_cart_outlined,
        title: AppStrings.cartEmptyTitle,
        subtitle: AppStrings.cartEmptySubtitle,
      ),
    );
  }
}
