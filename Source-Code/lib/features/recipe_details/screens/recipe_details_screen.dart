import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/constants/app_strings.dart';
import '../../../model/ingredient.dart';
import '../../../model/recipe.dart';
import '../../../repositories/recipe_repository.dart';
import '../../../shared/widgets/coovika_components.dart';
import '../../../shared/widgets/recipe_visuals.dart';

class RecipeDetailsScreen extends StatefulWidget {
  const RecipeDetailsScreen({
    super.key,
    required this.recipe,
    required this.repository,
    required this.isFavorite,
  });

  final Recipe recipe;
  final RecipeRepository repository;
  final bool isFavorite;

  @override
  State<RecipeDetailsScreen> createState() => _RecipeDetailsScreenState();
}

class _RecipeDetailsScreenState extends State<RecipeDetailsScreen> {
  late bool _isFavorite = widget.isFavorite;
  late int _servings = widget.recipe.servings;
  final Set<int> _checkedIngredients = <int>{};
  bool _isSaving = false;
  bool _isCookingMode = false;
  int _currentStepIndex = 0;

  Future<void> _toggleFavorite() async {
    if (_isSaving) return;
    final bool next = !_isFavorite;
    setState(() {
      _isFavorite = next;
      _isSaving = true;
    });
    try {
      await widget.repository.setFavorite(widget.recipe.id, next);
    } catch (error) {
      if (!mounted) return;
      setState(() => _isFavorite = !next);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not update saved recipes: $error')),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          _isCookingMode
              ? AppStrings.recipeCookingModeLabel
              : AppStrings.recipeDetailsTitle,
        ),
        actions: <Widget>[
          IconButton(
            tooltip: _isFavorite
                ? AppStrings.recipeCardUnsave
                : AppStrings.recipeCardSave,
            onPressed: _isSaving ? null : _toggleFavorite,
            icon: Icon(_isFavorite ? Icons.bookmark : Icons.bookmark_border),
          ),
        ],
      ),
      body: _isCookingMode
          ? _buildCookingMode(context)
          : _buildDetails(context),
    );
  }

  Widget _buildDetails(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final TextTheme text = Theme.of(context).textTheme;
    final Recipe recipe = widget.recipe;

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppConstants.spacingMd,
        0,
        AppConstants.spacingMd,
        AppConstants.spacing2Xl,
      ),
      children: <Widget>[
        SizedBox(
          height: 224,
          child: CoovikaImageContainer(
            icon: RecipeVisuals.iconFor(recipe),
            semanticLabel: recipe.name,
          ),
        ),
        const SizedBox(height: AppConstants.spacingMd),
        Text(
          recipe.name,
          style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: AppConstants.spacingXs),
        Text(
          '${recipe.region.name}, ${recipe.region.state}',
          style: text.titleMedium?.copyWith(color: colors.primary),
        ),
        const SizedBox(height: AppConstants.spacingSm),
        Text(
          recipe.description,
          style: text.bodyLarge?.copyWith(
            color: colors.onSurfaceVariant,
            height: 1.4,
          ),
        ),
        const SizedBox(height: AppConstants.spacingMd),
        _RecipeFacts(recipe: recipe),
        const SizedBox(height: AppConstants.spacingLg),
        _buildIngredients(context),
        const SizedBox(height: AppConstants.spacingLg),
        _buildInstructions(context),
        const SizedBox(height: AppConstants.spacingLg),
        _buildCulturalBackground(context),
        const SizedBox(height: AppConstants.spacingLg),
        FilledButton.icon(
          onPressed: recipe.steps.isEmpty
              ? null
              : () => setState(() {
                  _isCookingMode = true;
                  _currentStepIndex = 0;
                }),
          icon: const Icon(Icons.play_arrow_rounded),
          label: const Text(AppStrings.recipeCookingMode),
        ),
      ],
    );
  }

  Widget _buildIngredients(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final Recipe recipe = widget.recipe;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: Text(
                AppStrings.recipeIngredients,
                style: text.titleLarge?.copyWith(fontWeight: FontWeight.w800),
              ),
            ),
            IconButton(
              tooltip: 'Decrease servings',
              onPressed: _servings <= 1
                  ? null
                  : () => setState(() => _servings--),
              icon: const Icon(Icons.remove_circle_outline),
            ),
            Text('$_servings ${AppStrings.recipeServings.toLowerCase()}'),
            IconButton(
              tooltip: 'Increase servings',
              onPressed: () => setState(() => _servings++),
              icon: const Icon(Icons.add_circle_outline),
            ),
          ],
        ),
        Text(
          AppStrings.recipeQuantityScalingNote,
          style: text.bodySmall?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppConstants.spacingSm),
        for (int index = 0; index < recipe.ingredients.length; index++)
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            value: _checkedIngredients.contains(index),
            onChanged: (bool? checked) {
              setState(() {
                if (checked == true) {
                  _checkedIngredients.add(index);
                } else {
                  _checkedIngredients.remove(index);
                }
              });
            },
            title: Text(
              recipe.ingredients[index].name,
              style: _checkedIngredients.contains(index)
                  ? text.bodyLarge?.copyWith(
                      decoration: TextDecoration.lineThrough,
                    )
                  : text.bodyLarge,
            ),
            subtitle: Text(
              '${_scaledQuantity(recipe.ingredients[index])}'
              '${recipe.ingredients[index].isOptional ? ' · Optional' : ''}',
            ),
            controlAffinity: ListTileControlAffinity.leading,
          ),
      ],
    );
  }

  String _scaledQuantity(Ingredient ingredient) {
    if (_servings == widget.recipe.servings) return ingredient.quantity;
    final RegExpMatch? amountMatch = RegExp(
      r'^(\d+(?:\.\d+)?)?([¼½¾⅓⅔⅛⅜⅝⅞]?)(.*)$',
    ).firstMatch(ingredient.quantity);
    if (amountMatch == null) return ingredient.quantity;
    final String? wholeNumber = amountMatch.group(1);
    final String? fraction = amountMatch.group(2);
    if ((wholeNumber == null || wholeNumber.isEmpty) &&
        (fraction == null || fraction.isEmpty)) {
      return ingredient.quantity;
    }

    const Map<String, double> fractions = <String, double>{
      '¼': 0.25,
      '½': 0.5,
      '¾': 0.75,
      '⅓': 1 / 3,
      '⅔': 2 / 3,
      '⅛': 0.125,
      '⅜': 0.375,
      '⅝': 0.625,
      '⅞': 0.875,
    };
    final double base =
        (wholeNumber == null ? 0 : double.parse(wholeNumber)) +
        (fractions[fraction] ?? 0);
    final double adjusted = base * _servings / widget.recipe.servings;
    final String formatted = adjusted
        .toStringAsFixed(2)
        .replaceFirst(RegExp(r'\.?0+$'), '');
    return '$formatted${amountMatch.group(3)}';
  }

  Widget _buildInstructions(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          AppStrings.recipeInstructions,
          style: text.titleLarge?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: AppConstants.spacingSm),
        for (final step in widget.recipe.steps)
          Card(
            child: ListTile(
              leading: CircleAvatar(child: Text('${step.number}')),
              title: Text(step.instruction),
              subtitle: step.durationMinutes == null
                  ? null
                  : Text(
                      '${step.durationMinutes} ${AppStrings.recipeCookingTimeUnit}',
                    ),
            ),
          ),
      ],
    );
  }

  Widget _buildCulturalBackground(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final TextTheme text = Theme.of(context).textTheme;
    final recipe = widget.recipe;
    return Card(
      color: colors.secondaryContainer.withValues(alpha: 0.48),
      child: Padding(
        padding: const EdgeInsets.all(AppConstants.spacingMd),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              AppStrings.recipeCulturalBackground,
              style: text.titleLarge?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: AppConstants.spacingSm),
            Text(
              '${recipe.region.name}, ${recipe.region.state}',
              style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            Text(recipe.region.description),
            const SizedBox(height: AppConstants.spacingSm),
            Text(
              recipe.culturalStory.title,
              style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: AppConstants.spacingXs),
            Text(recipe.culturalStory.narrative),
            const SizedBox(height: AppConstants.spacingSm),
            Text(
              recipe.culturalStory.tradition,
              style: text.bodyMedium?.copyWith(fontStyle: FontStyle.italic),
            ),
            const SizedBox(height: AppConstants.spacingMd),
            Text(
              AppStrings.recipeSampleStoryNotice,
              style: text.bodySmall?.copyWith(color: colors.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCookingMode(BuildContext context) {
    final Recipe recipe = widget.recipe;
    final step = recipe.steps[_currentStepIndex];
    final ColorScheme colors = Theme.of(context).colorScheme;
    final TextTheme text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.all(AppConstants.spacingLg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          LinearProgressIndicator(
            value: (_currentStepIndex + 1) / recipe.steps.length,
          ),
          const SizedBox(height: AppConstants.spacingLg),
          Text(
            '${_currentStepIndex + 1} of ${recipe.steps.length}',
            style: text.titleMedium?.copyWith(color: colors.primary),
          ),
          const Spacer(),
          CircleAvatar(
            radius: 34,
            backgroundColor: colors.primaryContainer,
            child: Text(
              '${step.number}',
              style: text.headlineSmall?.copyWith(
                color: colors.onPrimaryContainer,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(height: AppConstants.spacingLg),
          Text(
            step.instruction,
            style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
          ),
          if (step.durationMinutes != null) ...<Widget>[
            const SizedBox(height: AppConstants.spacingMd),
            Text(
              'About ${step.durationMinutes} ${AppStrings.recipeCookingTimeUnit}',
              style: text.titleMedium?.copyWith(color: colors.onSurfaceVariant),
            ),
          ],
          const Spacer(),
          Row(
            children: <Widget>[
              OutlinedButton(
                onPressed: _currentStepIndex == 0
                    ? null
                    : () => setState(() => _currentStepIndex--),
                child: const Text(AppStrings.recipeStepPrevious),
              ),
              const Spacer(),
              FilledButton(
                onPressed: () {
                  if (_currentStepIndex == recipe.steps.length - 1) {
                    setState(() => _isCookingMode = false);
                  } else {
                    setState(() => _currentStepIndex++);
                  }
                },
                child: Text(
                  _currentStepIndex == recipe.steps.length - 1
                      ? AppStrings.recipeCookingComplete
                      : AppStrings.recipeStepNext,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RecipeFacts extends StatelessWidget {
  const _RecipeFacts({required this.recipe});

  final Recipe recipe;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final TextTheme text = Theme.of(context).textTheme;
    return Wrap(
      spacing: AppConstants.spacingMd,
      runSpacing: AppConstants.spacingSm,
      children:
          <Widget>[
            _RecipeFact(
              icon: Icons.timer_outlined,
              label: AppStrings.recipePreparationTime,
              value: '${recipe.preparationTimeMinutes} min',
            ),
            _RecipeFact(
              icon: Icons.soup_kitchen_outlined,
              label: AppStrings.recipeCookTime,
              value: '${recipe.cookingTimeMinutes} min',
            ),
            _RecipeFact(
              icon: Icons.people_outline,
              label: AppStrings.recipeServings,
              value: '${recipe.servings}',
            ),
          ].map((Widget child) {
            return DecoratedBox(
              decoration: BoxDecoration(
                color: colors.surfaceContainerHighest.withValues(alpha: 0.55),
                borderRadius: BorderRadius.circular(AppConstants.radiusMedium),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppConstants.spacingSm,
                  vertical: AppConstants.spacingXs,
                ),
                child: DefaultTextStyle(
                  style: text.bodySmall ?? const TextStyle(),
                  child: child,
                ),
              ),
            );
          }).toList(),
    );
  }
}

class _RecipeFact extends StatelessWidget {
  const _RecipeFact({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Icon(icon, size: 18),
        const SizedBox(width: AppConstants.spacingXs),
        Text('$label $value'),
      ],
    );
  }
}
