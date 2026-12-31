import 'package:material_ui/material_ui.dart';

import '../core/constants/app_constants.dart';

/// Shared surface treatments used throughout Coovika.
abstract final class AppDecorations {
  static BoxDecoration hero(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    return BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: <Color>[colors.primary, colors.tertiary],
      ),
      borderRadius: BorderRadius.circular(AppConstants.radiusXLarge),
    );
  }

  static BoxDecoration iconTile(BuildContext context, {bool circular = false}) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    return BoxDecoration(
      color: colors.primaryContainer,
      borderRadius: circular
          ? null
          : BorderRadius.circular(AppConstants.radiusMedium),
      shape: circular ? BoxShape.circle : BoxShape.rectangle,
    );
  }

  static BoxDecoration imagePlaceholder(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    return BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: <Color>[colors.primaryContainer, colors.secondaryContainer],
      ),
      borderRadius: BorderRadius.circular(AppConstants.radiusMedium),
    );
  }

  static BoxDecoration outlinedSurface(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    return BoxDecoration(
      color: colors.surface,
      borderRadius: BorderRadius.circular(AppConstants.radiusLarge),
      border: Border.all(color: colors.outlineVariant),
    );
  }
}
