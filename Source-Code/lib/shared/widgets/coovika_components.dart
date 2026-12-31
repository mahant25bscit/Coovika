import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';
import '../../core/constants/app_strings.dart';
import '../../themes/app_decorations.dart';

class CoovikaButton extends StatelessWidget {
  const CoovikaButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.isLoading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    if (icon != null || isLoading) {
      return FilledButton.icon(
        onPressed: isLoading ? null : onPressed,
        icon: isLoading
            ? SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Theme.of(context).colorScheme.onPrimary,
                ),
              )
            : Icon(icon),
        label: Text(label),
      );
    }
    return FilledButton(onPressed: onPressed, child: Text(label));
  }
}

class CoovikaRecipeCard extends StatelessWidget {
  const CoovikaRecipeCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.price,
    this.rating,
    this.icon = Icons.restaurant,
    this.onTap,
  });

  final String title;
  final String subtitle;
  final String price;
  final String? rating;
  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final TextTheme text = Theme.of(context).textTheme;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppConstants.spacingSm),
          child: Row(
            children: <Widget>[
              CoovikaImageContainer(width: 92, height: 92, icon: icon),
              const SizedBox(width: AppConstants.spacingMd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: AppConstants.spacingXs),
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: AppConstants.spacingSm),
                    Row(
                      children: <Widget>[
                        Text(
                          price,
                          style: text.titleSmall?.copyWith(
                            color: colors.primary,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        if (rating != null) ...<Widget>[
                          const Spacer(),
                          Icon(
                            Icons.star_rounded,
                            size: 18,
                            color: colors.tertiary,
                          ),
                          const SizedBox(width: AppConstants.spacingXs),
                          Text(rating!, style: text.labelMedium),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class CoovikaCategoryChip extends StatelessWidget {
  const CoovikaCategoryChip({
    super.key,
    required this.label,
    required this.selected,
    this.onSelected,
  });

  final String label;
  final bool selected;
  final ValueChanged<bool>? onSelected;

  @override
  Widget build(BuildContext context) {
    return FilterChip(
      label: Text(label),
      selected: selected,
      showCheckmark: false,
      onSelected: onSelected,
    );
  }
}

class CoovikaSectionHeader extends StatelessWidget {
  const CoovikaSectionHeader({
    super.key,
    required this.title,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    return Row(
      children: <Widget>[
        Expanded(
          child: Text(
            title,
            style: text.titleLarge?.copyWith(fontWeight: FontWeight.w900),
          ),
        ),
        if (actionLabel != null)
          TextButton(onPressed: onAction, child: Text(actionLabel!)),
      ],
    );
  }
}

class CoovikaSearchField extends StatelessWidget {
  const CoovikaSearchField({
    super.key,
    required this.hintText,
    this.controller,
    this.onChanged,
    this.onSubmitted,
    this.showClearButton = false,
    this.onClear,
  });

  final String hintText;
  final TextEditingController? controller;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final bool showClearButton;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    return SearchBar(
      controller: controller,
      hintText: hintText,
      leading: const Icon(Icons.search),
      elevation: const WidgetStatePropertyAll<double>(0),
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      trailing: showClearButton && onClear != null
          ? <Widget>[
              IconButton(
                tooltip: AppStrings.exploreSearchClear,
                onPressed: onClear,
                icon: const Icon(Icons.close),
              ),
            ]
          : null,
    );
  }
}

class CoovikaImageContainer extends StatelessWidget {
  const CoovikaImageContainer({
    super.key,
    this.width,
    this.height,
    this.icon = Icons.fastfood_outlined,
    this.image,
    this.semanticLabel,
  });

  final double? width;
  final double? height;
  final IconData icon;
  final ImageProvider<Object>? image;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppConstants.radiusMedium),
      child: Container(
        width: width,
        height: height,
        decoration: AppDecorations.imagePlaceholder(context),
        child: image == null
            ? _placeholder(colors)
            : Image(
                image: image!,
                fit: BoxFit.cover,
                semanticLabel: semanticLabel,
                errorBuilder:
                    (
                      BuildContext context,
                      Object error,
                      StackTrace? stackTrace,
                    ) {
                      return _placeholder(colors, hasError: true);
                    },
              ),
      ),
    );
  }

  Widget _placeholder(ColorScheme colors, {bool hasError = false}) {
    return Center(
      child: Icon(
        hasError ? Icons.broken_image_outlined : icon,
        size: 38,
        color: colors.onPrimaryContainer,
      ),
    );
  }
}

class CoovikaLoadingIndicator extends StatelessWidget {
  const CoovikaLoadingIndicator({super.key, this.message});

  final String? message;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const CircularProgressIndicator(),
          if (message != null) ...<Widget>[
            const SizedBox(height: AppConstants.spacingMd),
            Text(message!, style: text.bodyMedium),
          ],
        ],
      ),
    );
  }
}

class CoovikaEmptyState extends StatelessWidget {
  const CoovikaEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final TextTheme text = Theme.of(context).textTheme;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppConstants.spacingLg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: 104,
              height: 104,
              decoration: BoxDecoration(
                color: colors.primaryContainer,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 48, color: colors.onPrimaryContainer),
            ),
            const SizedBox(height: AppConstants.spacingLg),
            Text(
              title,
              textAlign: TextAlign.center,
              style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: AppConstants.spacingSm),
            Text(
              message,
              textAlign: TextAlign.center,
              style: text.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
                height: 1.4,
              ),
            ),
            if (actionLabel != null && onAction != null) ...<Widget>[
              const SizedBox(height: AppConstants.spacingLg),
              CoovikaButton(label: actionLabel!, onPressed: onAction),
            ],
          ],
        ),
      ),
    );
  }
}

class CoovikaErrorState extends StatelessWidget {
  const CoovikaErrorState({super.key, required this.message, this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return CoovikaEmptyState(
      icon: Icons.error_outline,
      title: AppStrings.componentErrorTitle,
      message: message,
      actionLabel: onRetry == null ? null : AppStrings.componentRetry,
      onAction: onRetry,
    );
  }
}
