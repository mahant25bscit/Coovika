import 'package:material_ui/material_ui.dart';

import '../../core/utils/category_icons.dart';
import '../../core/utils/ingredient_scaler.dart';
import '../../core/utils/time_formatter.dart';
import '../../data/sources/sample_categories.dart';
import '../../models/recipe.dart';
import '../../services/cookiva_scope.dart';
import '../../services/recipe_share_service.dart';
import '../../widgets/dietary_mark.dart';
import '../../widgets/empty_state_view.dart';
import '../../widgets/recipe_image.dart';
import '../cooking/cooking_mode_screen.dart';
import '../heritage/heritage_stories_screen.dart';
import '../planner/meal_planner_screen.dart';
import 'share_recipe_sheet.dart';

/// Pushes the recipe details screen onto the root navigator.
Future<void> openRecipeDetails(BuildContext context, Recipe recipe) {
  return Navigator.of(context, rootNavigator: true).push(
    MaterialPageRoute<void>(
      builder: (_) => RecipeDetailsScreen(recipeId: recipe.id),
    ),
  );
}

/// Full recipe view: hero artwork, cultural origin, stats, checkable
/// ingredients, numbered method, cooking tips and a favourite toggle.
class RecipeDetailsScreen extends StatefulWidget {
  const RecipeDetailsScreen({
    super.key,
    required this.recipeId,
    this.shareGateway = const PlatformRecipeShareGateway(),
  });

  final String recipeId;
  final RecipeShareGateway shareGateway;

  @override
  State<RecipeDetailsScreen> createState() => _RecipeDetailsScreenState();
}

class _RecipeDetailsScreenState extends State<RecipeDetailsScreen> {
  final Set<int> _checkedIngredients = <int>{};
  int? _servingsOverride;

  void _toggleIngredient(int index, bool checked) {
    setState(() {
      if (checked) {
        _checkedIngredients.add(index);
      } else {
        _checkedIngredients.remove(index);
      }
    });
  }

  void _changeServings(int current, int delta) {
    final next = (current + delta).clamp(
      IngredientScaler.minServings,
      IngredientScaler.maxServings,
    );
    setState(() => _servingsOverride = next);
  }

  void _resetServings() {
    setState(() => _servingsOverride = null);
  }

  Future<void> _planMeal(Recipe recipe) async {
    final saved = await showAddToMealPlanSheet(context, recipe);
    if (saved == true && mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text('${recipe.name} saved to your meal plan.')),
        );
    }
  }

  Future<void> _shareRecipe(Recipe recipe) {
    return showRecipeShareSheet(
      context,
      recipe,
      gateway: widget.shareGateway,
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = CookivaScope.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final recipe = state.recipeById(widget.recipeId);

    if (recipe == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Recipe unavailable')),
        body: EmptyStateView(
          icon: Icons.menu_book_rounded,
          title: 'Recipe not found',
          message:
              'This recipe is not part of the offline collection on this device.',
          actionLabel: 'Go back',
          onAction: () => Navigator.of(context).maybePop(),
        ),
      );
    }

    final isFavourite = state.isFavourite(recipe.id);
    final checkedCount = _checkedIngredients.length;
    final servings = _servingsOverride ?? recipe.servings;
    final isScaled = servings != recipe.servings;
    final scaledIngredients = IngredientScaler.scaleIngredients(
      recipe.ingredients,
      originalServings: recipe.servings,
      targetServings: servings,
    );
    final heritageStory = state.heritageStoryForRegion(recipe.region);

    return Scaffold(
      body: CustomScrollView(
        slivers: <Widget>[
          SliverAppBar(
            pinned: true,
            expandedHeight: 290,
            backgroundColor: scheme.surfaceContainerLowest,
            surfaceTintColor: Colors.transparent,
            leadingWidth: 64,
            leading: Center(
              child: _OverlayIconButton(
                icon: Icons.arrow_back_rounded,
                tooltip: 'Back',
                onPressed: () => Navigator.of(context).maybePop(),
              ),
            ),
            actions: <Widget>[
              _OverlayIconButton(
                key: const Key('details_share_button'),
                icon: Icons.ios_share_rounded,
                tooltip: 'Share recipe',
                onPressed: () => _shareRecipe(recipe),
              ),
              const SizedBox(width: 8),
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: _OverlayIconButton(
                  icon: isFavourite
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                  tooltip: isFavourite
                      ? 'Remove ${recipe.name} from favourites'
                      : 'Add ${recipe.name} to favourites',
                  iconColor: isFavourite ? scheme.primary : scheme.onSurface,
                  onPressed: () => state.toggleFavourite(recipe.id),
                ),
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              collapseMode: CollapseMode.parallax,
              background: Stack(
                fit: StackFit.expand,
                children: <Widget>[
                  RecipeImage(
                    assetPath: recipe.image,
                    semanticLabel: '${recipe.name} illustration',
                  ),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: <Color>[
                          Colors.black.withValues(alpha: 0.18),
                          Colors.transparent,
                          Colors.black.withValues(alpha: 0.12),
                        ],
                        stops: const <double>[0.0, 0.35, 1.0],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 780),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 40),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: <Widget>[
                          _InfoChip(
                            icon: recipeCategoryIcon(recipe.category),
                            label: SampleCategories.labelFor(recipe.category),
                          ),
                          _InfoChip(
                            icon: Icons.location_on_rounded,
                            label: recipe.region,
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: scheme.surface,
                              borderRadius: BorderRadius.circular(999),
                              border:
                                  Border.all(color: scheme.outlineVariant),
                            ),
                            child: DietaryMark(
                              isVegetarian: recipe.isVegetarian,
                              size: 15,
                              showLabel: true,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Text(
                        recipe.name,
                        style: theme.textTheme.headlineMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        recipe.description,
                        style: theme.textTheme.bodyLarge?.copyWith(
                          color: scheme.onSurfaceVariant,
                          height: 1.5,
                        ),
                      ),
                      const SizedBox(height: 20),
                      _StatsCard(recipe: recipe, servings: servings),
                      const SizedBox(height: 14),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: <Widget>[
                          FilledButton.icon(
                            key: const Key('details_start_cooking_button'),
                            onPressed: () => openCookingMode(context, recipe),
                            icon: const Icon(
                              Icons.play_circle_outline_rounded,
                              size: 19,
                            ),
                            label: const Text('Start cooking'),
                          ),
                          OutlinedButton.icon(
                            key: const Key('details_plan_meal_button'),
                            onPressed: () => _planMeal(recipe),
                            icon: const Icon(
                              Icons.calendar_month_outlined,
                              size: 18,
                            ),
                            label: const Text('Plan meal'),
                          ),
                          OutlinedButton.icon(
                            key: const Key('details_share_action_button'),
                            onPressed: () => _shareRecipe(recipe),
                            icon: const Icon(Icons.ios_share_rounded, size: 18),
                            label: const Text('Share'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Card(
                        color: scheme.tertiaryContainer,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                          side: BorderSide(
                            color: scheme.tertiary.withValues(alpha: 0.25),
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Row(
                                children: <Widget>[
                                  Icon(
                                    Icons.public_rounded,
                                    size: 20,
                                    color: scheme.onTertiaryContainer,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Cultural roots',
                                    style: theme.textTheme.titleMedium?.copyWith(
                                      color: scheme.onTertiaryContainer,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                recipe.culturalOrigin,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: scheme.onTertiaryContainer,
                                  height: 1.55,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Card(
                        key: const Key('details_heritage_card'),
                        color: scheme.surfaceContainerLow,
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Row(
                                children: <Widget>[
                                  Icon(
                                    Icons.auto_stories_outlined,
                                    size: 20,
                                    color: scheme.primary,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Heritage & story',
                                    style: theme.textTheme.titleMedium
                                        ?.copyWith(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              if (heritageStory != null) ...<Widget>[
                                Text(
                                  heritageStory.title,
                                  key: const Key('details_heritage_title'),
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  heritageStory.lead,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                    height: 1.5,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                const HeritageSampleNotice(compact: true),
                                const SizedBox(height: 12),
                                SizedBox(
                                  width: double.infinity,
                                  child: OutlinedButton.icon(
                                    key: const Key('details_heritage_button'),
                                    onPressed: () => openHeritageStory(
                                      context,
                                      recipe.region,
                                    ),
                                    icon: const Icon(
                                      Icons.menu_book_rounded,
                                      size: 18,
                                    ),
                                    label: Text(
                                      'Read the ${recipe.region} story',
                                    ),
                                  ),
                                ),
                              ] else
                                Text(
                                  'No heritage note is bundled for this '
                                  'region yet.',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 28),
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: Text(
                              'Ingredients',
                              style: theme.textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          if (checkedCount > 0)
                            TextButton(
                              onPressed: () =>
                                  setState(_checkedIngredients.clear),
                              child: const Text('Reset'),
                            ),
                          const SizedBox(width: 4),
                          Text(
                            '$checkedCount of ${recipe.ingredients.length} ready',
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Container(
                        key: const Key('servings_control'),
                        padding: const EdgeInsets.fromLTRB(12, 6, 4, 6),
                        decoration: BoxDecoration(
                          color: scheme.surfaceContainerLow,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: scheme.outlineVariant),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: <Widget>[
                            Row(
                              children: <Widget>[
                                Icon(
                                  Icons.people_alt_outlined,
                                  size: 18,
                                  color: scheme.primary,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: <Widget>[
                                      Text(
                                        'Servings',
                                        style: theme.textTheme.labelLarge
                                            ?.copyWith(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      Text(
                                        isScaled
                                            ? 'Scaled from ${recipe.servings}'
                                            : 'Original recipe',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: theme.textTheme.labelSmall
                                            ?.copyWith(
                                          color: scheme.onSurfaceVariant,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  key: const Key('servings_decrease'),
                                  tooltip: 'Fewer servings',
                                  onPressed:
                                      servings > IngredientScaler.minServings
                                          ? () => _changeServings(servings, -1)
                                          : null,
                                  icon: const Icon(
                                    Icons.remove_circle_outline_rounded,
                                  ),
                                ),
                                ConstrainedBox(
                                  constraints:
                                      const BoxConstraints(minWidth: 28),
                                  child: Text(
                                    '$servings',
                                    key: const Key('servings_value'),
                                    textAlign: TextAlign.center,
                                    style:
                                        theme.textTheme.titleMedium?.copyWith(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                IconButton(
                                  key: const Key('servings_increase'),
                                  tooltip: 'More servings',
                                  onPressed:
                                      servings < IngredientScaler.maxServings
                                          ? () => _changeServings(servings, 1)
                                          : null,
                                  icon: const Icon(
                                    Icons.add_circle_outline_rounded,
                                  ),
                                ),
                              ],
                            ),
                            if (isScaled)
                              Align(
                                alignment: Alignment.centerRight,
                                child: Padding(
                                  padding: const EdgeInsets.only(right: 4),
                                  child: TextButton.icon(
                                    key: const Key('servings_reset'),
                                    onPressed: _resetServings,
                                    style: TextButton.styleFrom(
                                      visualDensity: VisualDensity.compact,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                      ),
                                    ),
                                    icon: const Icon(
                                      Icons.restart_alt_rounded,
                                      size: 16,
                                    ),
                                    label: Text(
                                      'Original (${recipe.servings})',
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      if (isScaled) ...<Widget>[
                        const SizedBox(height: 8),
                        Text(
                          'Quantities are scaled for $servings servings. '
                          'Text quantities like “to taste” stay as written.',
                          key: const Key('ingredients_scaled_note'),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                            height: 1.4,
                          ),
                        ),
                      ],
                      const SizedBox(height: 10),
                      Card(
                        child: Column(
                          children: <Widget>[
                            for (var i = 0;
                                i < recipe.ingredients.length;
                                i++) ...<Widget>[
                              if (i > 0)
                                Divider(
                                  height: 1,
                                  indent: 16,
                                  endIndent: 16,
                                  color: scheme.outlineVariant
                                      .withValues(alpha: 0.6),
                                ),
                              CheckboxListTile(
                                key: ValueKey<String>(
                                  'ingredient_checkbox_$i',
                                ),
                                value: _checkedIngredients.contains(i),
                                onChanged: (value) =>
                                    _toggleIngredient(i, value ?? false),
                                controlAffinity:
                                    ListTileControlAffinity.leading,
                                activeColor: scheme.primary,
                                checkColor: scheme.onPrimary,
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                ),
                                dense: true,
                                title: Text(
                                  scaledIngredients[i],
                                  key: ValueKey<String>(
                                    'ingredient_text_$i',
                                  ),
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    decoration: _checkedIngredients.contains(i)
                                        ? TextDecoration.lineThrough
                                        : null,
                                    color: _checkedIngredients.contains(i)
                                        ? scheme.onSurfaceVariant
                                        : scheme.onSurface,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      if (checkedCount == recipe.ingredients.length) ...<Widget>[
                        const SizedBox(height: 10),
                        Row(
                          children: <Widget>[
                            Icon(
                              Icons.check_circle_rounded,
                              size: 18,
                              color: scheme.tertiary,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'All ingredients ready — happy cooking!',
                              style: theme.textTheme.labelLarge?.copyWith(
                                color: scheme.tertiary,
                              ),
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 28),
                      Text(
                        'Method',
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${recipe.instructions.length} simple steps',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 14),
                      for (var i = 0;
                          i < recipe.instructions.length;
                          i++) ...<Widget>[
                        Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Container(
                                width: 32,
                                height: 32,
                                decoration: BoxDecoration(
                                  color: scheme.primaryContainer,
                                  shape: BoxShape.circle,
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  '${i + 1}',
                                  style: theme.textTheme.labelLarge?.copyWith(
                                    color: scheme.onPrimaryContainer,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.only(top: 4),
                                  child: Text(
                                    recipe.instructions[i],
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      height: 1.55,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 12),
                      Text(
                        'Cooking tips',
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 12),
                      for (final tip in recipe.cookingTips) ...<Widget>[
                        Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: scheme.surfaceContainerLow,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: scheme.outlineVariant),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Icon(
                                Icons.lightbulb_outline_rounded,
                                size: 20,
                                color: scheme.primary,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  tip,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    height: 1.5,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 18),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          key: const Key('details_favourite_button'),
                          onPressed: () => state.toggleFavourite(recipe.id),
                          style: FilledButton.styleFrom(
                            backgroundColor: isFavourite
                                ? scheme.secondary
                                : scheme.primary,
                            foregroundColor: isFavourite
                                ? scheme.onSecondary
                                : scheme.onPrimary,
                            minimumSize: const Size.fromHeight(52),
                          ),
                          icon: Icon(
                            isFavourite
                                ? Icons.favorite_rounded
                                : Icons.favorite_border_rounded,
                          ),
                          label: Text(
                            isFavourite
                                ? 'Saved to favourites'
                                : 'Add to favourites',
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Icon(
                            Icons.info_outline_rounded,
                            size: 16,
                            color: scheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'Curated sample recipe. Regional methods and ingredients vary between households and communities.',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _OverlayIconButton extends StatelessWidget {
  const _OverlayIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.iconColor,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Tooltip(
      message: tooltip,
      child: Material(
        color: scheme.surface.withValues(alpha: 0.94),
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        elevation: 1,
        child: InkWell(
          onTap: onPressed,
          customBorder: const CircleBorder(),
          child: SizedBox(
            width: 48,
            height: 48,
            child: Icon(icon, size: 22, color: iconColor ?? scheme.onSurface),
          ),
        ),
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: scheme.primaryContainer,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 15, color: scheme.onPrimaryContainer),
          const SizedBox(width: 5),
          Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(
              color: scheme.onPrimaryContainer,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatsCard extends StatelessWidget {
  const _StatsCard({required this.recipe, required this.servings});

  final Recipe recipe;
  final int servings;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        child: Row(
          children: <Widget>[
            Expanded(
              child: _StatTile(
                icon: Icons.timer_outlined,
                label: 'Prep time',
                value: TimeFormatter.formatMinutes(recipe.preparationTime),
              ),
            ),
            SizedBox(
              height: 42,
              child: VerticalDivider(color: scheme.outlineVariant),
            ),
            Expanded(
              child: _StatTile(
                icon: Icons.local_fire_department_outlined,
                label: 'Cook time',
                value: TimeFormatter.formatMinutes(recipe.cookingTime),
              ),
            ),
            SizedBox(
              height: 42,
              child: VerticalDivider(color: scheme.outlineVariant),
            ),
            Expanded(
              child: _StatTile(
                icon: Icons.people_alt_outlined,
                label: 'Serves',
                value: '$servings',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Column(
      children: <Widget>[
        Icon(icon, size: 20, color: scheme.primary),
        const SizedBox(height: 6),
        Text(
          value,
          textAlign: TextAlign.center,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          textAlign: TextAlign.center,
          style: theme.textTheme.labelSmall?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
