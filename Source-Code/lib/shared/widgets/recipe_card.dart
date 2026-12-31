import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';
import '../../core/constants/app_strings.dart';
import '../../model/recipe.dart';
import 'coovika_components.dart';
import 'recipe_visuals.dart';

enum RecipeCardLayout { list, grid }

/// Recipe card with artwork, regional context, cooking time and saved state.
class RecipeCard extends StatelessWidget {
  const RecipeCard({
    super.key,
    required this.recipe,
    required this.layout,
    required this.isFavorite,
    this.image,
    this.onFavoriteChanged,
    this.onTap,
  });

  final Recipe recipe;
  final RecipeCardLayout layout;
  final bool isFavorite;
  final ImageProvider<Object>? image;
  final ValueChanged<bool>? onFavoriteChanged;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return layout == RecipeCardLayout.grid
        ? _buildGridCard(context)
        : _buildListCard(context);
  }

  Widget _buildListCard(BuildContext context) {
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
              CoovikaImageContainer(
                width: 104,
                height: 116,
                icon: RecipeVisuals.iconFor(recipe),
                image: image,
                semanticLabel: recipe.name,
              ),
              const SizedBox(width: AppConstants.spacingMd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            recipe.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: text.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        _FavoriteButton(
                          isFavorite: isFavorite,
                          onChanged: onFavoriteChanged,
                        ),
                      ],
                    ),
                    Text(
                      '${recipe.region.name} · ${recipe.region.state}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: AppConstants.spacingSm),
                    _RecipeMetadata(recipe: recipe),
                    const SizedBox(height: AppConstants.spacingXs),
                    Text(
                      '₹${recipe.priceRupees}',
                      style: text.titleSmall?.copyWith(
                        color: colors.primary,
                        fontWeight: FontWeight.w900,
                      ),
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

  Widget _buildGridCard(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final TextTheme text = Theme.of(context).textTheme;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            SizedBox(
              height: 128,
              child: Stack(
                fit: StackFit.expand,
                children: <Widget>[
                  CoovikaImageContainer(
                    icon: RecipeVisuals.iconFor(recipe),
                    image: image,
                    semanticLabel: recipe.name,
                  ),
                  Positioned(
                    top: AppConstants.spacingXs,
                    right: AppConstants.spacingXs,
                    child: _FavoriteButton(
                      isFavorite: isFavorite,
                      onChanged: onFavoriteChanged,
                      filledBackground: true,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(AppConstants.spacingSm),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      recipe.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: text.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: AppConstants.spacingXs),
                    Text(
                      recipe.region.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    const Spacer(),
                    _RecipeMetadata(recipe: recipe),
                    const SizedBox(height: AppConstants.spacingXs),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            '₹${recipe.priceRupees}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: text.titleSmall?.copyWith(
                              color: colors.primary,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                        Icon(
                          Icons.star_rounded,
                          size: 16,
                          color: colors.tertiary,
                        ),
                        const SizedBox(width: AppConstants.spacingXs),
                        Text(
                          recipe.rating.toStringAsFixed(1),
                          style: text.labelMedium,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RecipeMetadata extends StatelessWidget {
  const _RecipeMetadata({required this.recipe});

  final Recipe recipe;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final TextTheme text = Theme.of(context).textTheme;

    return Wrap(
      spacing: AppConstants.spacingSm,
      runSpacing: AppConstants.spacingXs,
      children: <Widget>[
        Icon(Icons.schedule_outlined, size: 16, color: colors.onSurfaceVariant),
        const SizedBox(width: AppConstants.spacingXs),
        Text(
          '${recipe.cookingTimeMinutes} ${AppStrings.recipeCookingTimeUnit}',
          style: text.labelMedium?.copyWith(color: colors.onSurfaceVariant),
        ),
        Icon(Icons.star_rounded, size: 16, color: colors.tertiary),
        const SizedBox(width: AppConstants.spacingXs),
        Text(recipe.rating.toStringAsFixed(1), style: text.labelMedium),
      ],
    );
  }
}

class _FavoriteButton extends StatelessWidget {
  const _FavoriteButton({
    required this.isFavorite,
    required this.onChanged,
    this.filledBackground = false,
  });

  final bool isFavorite;
  final ValueChanged<bool>? onChanged;
  final bool filledBackground;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    return IconButton(
      visualDensity: VisualDensity.compact,
      tooltip: isFavorite
          ? AppStrings.recipeCardUnsave
          : AppStrings.recipeCardSave,
      onPressed: onChanged == null ? null : () => onChanged!(!isFavorite),
      style: filledBackground
          ? IconButton.styleFrom(
              backgroundColor: colors.surface.withValues(alpha: 0.94),
            )
          : null,
      icon: AnimatedSwitcher(
        duration: const Duration(milliseconds: 180),
        child: Icon(
          isFavorite ? Icons.bookmark : Icons.bookmark_border,
          key: ValueKey<bool>(isFavorite),
          color: isFavorite ? colors.primary : colors.onSurfaceVariant,
        ),
      ),
    );
  }
}
