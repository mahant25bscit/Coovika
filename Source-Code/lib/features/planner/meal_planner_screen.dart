import 'package:material_ui/material_ui.dart';

import '../../models/meal_plan.dart';
import '../../models/recipe.dart';
import '../../services/cookiva_scope.dart';
import '../../services/cookiva_state.dart';
import '../../widgets/recipe_image.dart';
import '../recipes/recipe_details_screen.dart';
import 'shopping_list_screen.dart';

/// Pushes the weekly meal planner onto the root navigator.
Future<void> openMealPlanner(BuildContext context) {
  return Navigator.of(context, rootNavigator: true).push(
    MaterialPageRoute<void>(
      builder: (_) => const MealPlannerScreen(),
    ),
  );
}

/// Opens the small bottom sheet that adds [recipe] to a chosen day and slot.
/// Returns `true` when a meal was saved.
Future<bool?> showAddToMealPlanSheet(BuildContext context, Recipe recipe) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _AddToMealPlanSheet(recipe: recipe),
  );
}

class _AddToMealPlanSheet extends StatefulWidget {
  const _AddToMealPlanSheet({required this.recipe});

  final Recipe recipe;

  @override
  State<_AddToMealPlanSheet> createState() => _AddToMealPlanSheetState();
}

class _AddToMealPlanSheetState extends State<_AddToMealPlanSheet> {
  late DateTime _selectedDate;
  MealSlot _selectedSlot = MealSlot.dinner;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _selectedDate = MealPlanDate.today();
  }

  Future<void> _confirm() async {
    if (_saving) return;
    setState(() => _saving = true);
    final state = CookivaScope.read(context);
    await state.planMeal(
      MealPlanEntry(
        date: _selectedDate,
        slot: _selectedSlot,
        recipeId: widget.recipe.id,
      ),
    );
    if (!mounted) return;
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final state = CookivaScope.of(context);
    final today = MealPlanDate.today();
    final days = List<DateTime>.generate(
      7,
      (index) => MealPlanDate.addDays(today, index),
      growable: false,
    );
    final existing = state.mealEntryFor(_selectedDate, _selectedSlot);
    final existingRecipe =
        existing == null ? null : state.recipeById(existing.recipeId);
    final alreadyPlanned =
        existing != null && existing.recipeId == widget.recipe.id;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: scheme.primaryContainer,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.event_available_rounded,
                      size: 21,
                      color: scheme.onPrimaryContainer,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'Plan meal',
                          key: const Key('plan_meal_sheet_title'),
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          widget.recipe.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close plan meal sheet',
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                'Day',
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  for (final day in days)
                    ChoiceChip(
                      key: ValueKey<String>(
                        'plan_meal_date_${MealPlanDate.key(day)}',
                      ),
                      label: Text(
                        day == today
                            ? 'Today'
                            : '${MealPlanDate.weekdayShort[day.weekday - 1]} '
                                '${day.day} ${MealPlanDate.monthShort[day.month - 1]}',
                      ),
                      selected: MealPlanDate.key(day) ==
                          MealPlanDate.key(_selectedDate),
                      onSelected: (_) =>
                          setState(() => _selectedDate = day),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                'Meal',
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  for (final slot in MealSlot.values)
                    ChoiceChip(
                      key: ValueKey<String>('plan_meal_slot_${slot.id}'),
                      label: Text(slot.label),
                      selected: slot == _selectedSlot,
                      onSelected: (_) =>
                          setState(() => _selectedSlot = slot),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              if (existing != null && existingRecipe != null) ...<Widget>[
                Container(
                  key: const Key('plan_meal_replace_note'),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: alreadyPlanned
                        ? scheme.tertiaryContainer
                        : scheme.secondaryContainer,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Icon(
                        alreadyPlanned
                            ? Icons.check_circle_outline_rounded
                            : Icons.swap_horiz_rounded,
                        size: 18,
                        color: alreadyPlanned
                            ? scheme.onTertiaryContainer
                            : scheme.onSecondaryContainer,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          alreadyPlanned
                              ? '${widget.recipe.name} is already planned for '
                                  '${_selectedSlot.label.toLowerCase()} on '
                                  '${MealPlanDate.formatDayShort(_selectedDate)}.'
                              : 'This will replace ${existingRecipe.name} in '
                                  '${_selectedSlot.label.toLowerCase()} on '
                                  '${MealPlanDate.formatDayShort(_selectedDate)}.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: alreadyPlanned
                                ? scheme.onTertiaryContainer
                                : scheme.onSecondaryContainer,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
              ],
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  key: const Key('plan_meal_confirm'),
                  onPressed: _saving ? null : _confirm,
                  icon: Icon(
                    existing == null
                        ? Icons.add_circle_outline_rounded
                        : Icons.swap_horiz_rounded,
                  ),
                  label: Text(
                    existing == null
                        ? 'Add to meal plan'
                        : (alreadyPlanned ? 'Keep this meal' : 'Replace meal'),
                  ),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(50),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Weekly meal planner: Monday-start weeks, a day strip and four slots per
/// day (Breakfast, Lunch, Dinner, Snacks). One recipe per slot.
class MealPlannerScreen extends StatefulWidget {
  const MealPlannerScreen({super.key});

  @override
  State<MealPlannerScreen> createState() => _MealPlannerScreenState();
}

class _MealPlannerScreenState extends State<MealPlannerScreen> {
  late DateTime _weekStart;
  late DateTime _selectedDate;

  @override
  void initState() {
    super.initState();
    final today = MealPlanDate.today();
    _weekStart = MealPlanDate.weekStart(today);
    _selectedDate = today;
  }

  void _changeWeek(int delta) {
    setState(() {
      _weekStart = MealPlanDate.addDays(_weekStart, 7 * delta);
      _selectedDate = MealPlanDate.addDays(_selectedDate, 7 * delta);
    });
  }

  void _goToToday() {
    final today = MealPlanDate.today();
    setState(() {
      _weekStart = MealPlanDate.weekStart(today);
      _selectedDate = today;
    });
  }

  Future<void> _pickRecipe(MealSlot slot) async {
    final state = CookivaScope.read(context);
    final current = state.mealEntryFor(_selectedDate, slot);
    final recipeId = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _RecipePickerSheet(
        recipes: state.recipes,
        slot: slot,
        date: _selectedDate,
        currentRecipeId: current?.recipeId,
      ),
    );
    if (recipeId == null || !mounted) return;
    await state.planMeal(
      MealPlanEntry(date: _selectedDate, slot: slot, recipeId: recipeId),
    );
    if (!mounted) return;
    final recipe = state.recipeById(recipeId);
    if (recipe != null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              '${recipe.name} planned for ${slot.label.toLowerCase()} on '
              '${MealPlanDate.formatDayShort(_selectedDate)}.',
            ),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final state = CookivaScope.of(context);
    final days = MealPlanDate.weekDays(_weekStart);
    final weekMealCount = state.mealsPlannedForWeek(_selectedDate);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Meal planner', key: Key('planner_title')),
        backgroundColor: scheme.surfaceContainerLowest,
        surfaceTintColor: Colors.transparent,
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 780),
            child: ListView(
              key: const Key('planner_scroll'),
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 32),
              children: <Widget>[
                Text(
                  'Plan your week',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Choose a day, then add or replace a recipe in any meal '
                  'slot. Your plan stays on this device.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: <Widget>[
                    IconButton(
                      key: const Key('planner_prev_week'),
                      tooltip: 'Previous week',
                      onPressed: () => _changeWeek(-1),
                      icon: const Icon(Icons.chevron_left_rounded),
                    ),
                    Expanded(
                      child: Text(
                        MealPlanDate.formatWeekRange(_weekStart),
                        key: const Key('planner_week_range'),
                        textAlign: TextAlign.center,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    IconButton(
                      key: const Key('planner_next_week'),
                      tooltip: 'Next week',
                      onPressed: () => _changeWeek(1),
                      icon: const Icon(Icons.chevron_right_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Align(
                  alignment: Alignment.center,
                  child: TextButton(
                    key: const Key('planner_today_button'),
                    onPressed: _goToToday,
                    child: const Text('Back to today'),
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: <Widget>[
                    for (final day in days)
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 2),
                          child: _DayChip(
                            day: day,
                            selected: MealPlanDate.key(day) ==
                                MealPlanDate.key(_selectedDate),
                            hasMeals: state.entriesForDate(day).isNotEmpty,
                            onTap: () =>
                                setState(() => _selectedDate = day),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 18),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        MealPlanDate.formatDayLong(_selectedDate),
                        key: const Key('planner_selected_day'),
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    if (MealPlanDate.key(_selectedDate) ==
                        MealPlanDate.key(MealPlanDate.today()))
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: scheme.primaryContainer,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          'Today',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: scheme.onPrimaryContainer,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                for (final slot in MealSlot.values) ...<Widget>[
                  _SlotCard(
                    slot: slot,
                    date: _selectedDate,
                    entry: state.mealEntryFor(_selectedDate, slot),
                    recipe: _recipeForSlot(state, slot),
                    onAddOrChange: () => _pickRecipe(slot),
                    onRemove: () async {
                      await state.removeMeal(_selectedDate, slot);
                    },
                    onOpenRecipe: (recipe) => openRecipeDetails(context, recipe),
                  ),
                  const SizedBox(height: 10),
                ],
                const SizedBox(height: 8),
                Card(
                  color: scheme.surfaceContainerLow,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            Icon(
                              Icons.calendar_month_rounded,
                              size: 20,
                              color: scheme.primary,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                '$weekMealCount '
                                '${weekMealCount == 1 ? 'meal' : 'meals'} '
                                'planned this week',
                                key: const Key('planner_week_summary'),
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Turn planned meals into a combined shopping list '
                          'with one tap.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.tonalIcon(
                            key: const Key('planner_shopping_list_button'),
                            onPressed: () => openShoppingList(context),
                            icon: const Icon(Icons.shopping_bag_outlined),
                            label: const Text('Open shopping list'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Recipe? _recipeForSlot(CookivaState state, MealSlot slot) {
    final entry = state.mealEntryFor(_selectedDate, slot);
    if (entry == null) return null;
    return state.recipeById(entry.recipeId);
  }
}

class _DayChip extends StatelessWidget {
  const _DayChip({
    required this.day,
    required this.selected,
    required this.hasMeals,
    required this.onTap,
  });

  final DateTime day;
  final bool selected;
  final bool hasMeals;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final foreground = selected ? scheme.onPrimary : scheme.onSurface;
    return Material(
      color: selected ? scheme.primary : scheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        key: ValueKey<String>('planner_day_${MealPlanDate.key(day)}'),
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                MealPlanDate.weekdayShort[day.weekday - 1],
                maxLines: 1,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: selected
                      ? scheme.onPrimary.withValues(alpha: 0.9)
                      : scheme.onSurfaceVariant,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${day.day}',
                maxLines: 1,
                style: theme.textTheme.titleSmall?.copyWith(
                  color: foreground,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 3),
              Container(
                width: 5,
                height: 5,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: hasMeals
                      ? (selected ? scheme.onPrimary : scheme.primary)
                      : Colors.transparent,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SlotCard extends StatelessWidget {
  const _SlotCard({
    required this.slot,
    required this.date,
    required this.entry,
    required this.recipe,
    required this.onAddOrChange,
    required this.onRemove,
    required this.onOpenRecipe,
  });

  final MealSlot slot;
  final DateTime date;
  final MealPlanEntry? entry;
  final Recipe? recipe;
  final VoidCallback onAddOrChange;
  final VoidCallback onRemove;
  final ValueChanged<Recipe> onOpenRecipe;

  IconData get _icon => switch (slot) {
        MealSlot.breakfast => Icons.free_breakfast_outlined,
        MealSlot.lunch => Icons.lunch_dining_outlined,
        MealSlot.dinner => Icons.dinner_dining_outlined,
        MealSlot.snacks => Icons.cookie_outlined,
      };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final recipe = this.recipe;
    return Card(
      key: ValueKey<String>('planner_slot_${slot.id}'),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: recipe != null ? () => onOpenRecipe(recipe) : onAddOrChange,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 6, 10),
          child: Row(
            children: <Widget>[
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: scheme.secondaryContainer,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  _icon,
                  size: 21,
                  color: scheme.onSecondaryContainer,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      slot.label,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.4,
                      ),
                    ),
                    const SizedBox(height: 2),
                    if (recipe != null)
                      Text(
                        recipe.name,
                        key: ValueKey<String>(
                          'planner_slot_recipe_${slot.id}',
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      )
                    else
                      Text(
                        'Nothing planned yet',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ),
              if (recipe != null) ...<Widget>[
                IconButton(
                  key: ValueKey<String>('planner_change_${slot.id}'),
                  tooltip: 'Change ${slot.label.toLowerCase()} meal',
                  onPressed: onAddOrChange,
                  icon: const Icon(Icons.swap_horiz_rounded),
                ),
                IconButton(
                  key: ValueKey<String>('planner_remove_${slot.id}'),
                  tooltip: 'Remove ${slot.label.toLowerCase()} meal',
                  onPressed: onRemove,
                  icon: const Icon(Icons.delete_outline_rounded),
                ),
              ] else
                IconButton(
                  key: ValueKey<String>('planner_add_${slot.id}'),
                  tooltip: 'Plan ${slot.label.toLowerCase()}',
                  onPressed: onAddOrChange,
                  icon: const Icon(Icons.add_circle_outline_rounded),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RecipePickerSheet extends StatefulWidget {
  const _RecipePickerSheet({
    required this.recipes,
    required this.slot,
    required this.date,
    required this.currentRecipeId,
  });

  final List<Recipe> recipes;
  final MealSlot slot;
  final DateTime date;
  final String? currentRecipeId;

  @override
  State<_RecipePickerSheet> createState() => _RecipePickerSheetState();
}

class _RecipePickerSheetState extends State<_RecipePickerSheet> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final query = _query.trim().toLowerCase();
    final filtered = widget.recipes.where((recipe) {
      if (query.isEmpty) return true;
      return recipe.name.toLowerCase().contains(query) ||
          recipe.region.toLowerCase().contains(query);
    }).toList(growable: false);

    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.88,
        ),
        child: Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 12, 6),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            widget.currentRecipeId == null
                                ? 'Choose a recipe'
                                : 'Change recipe',
                            key: const Key('planner_picker_title'),
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            '${widget.slot.label} • '
                            '${MealPlanDate.formatDayShort(widget.date)}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Close recipe picker',
                      onPressed: () => Navigator.of(context).maybePop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
                child: TextField(
                  key: const Key('planner_recipe_search'),
                  controller: _searchController,
                  onChanged: (value) => setState(() => _query = value),
                  decoration: InputDecoration(
                    hintText: 'Search recipes or regions',
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: _query.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Clear search',
                            icon: const Icon(Icons.close_rounded),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _query = '');
                            },
                          ),
                  ),
                ),
              ),
              Flexible(
                child: filtered.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.all(28),
                        child: Text(
                          'No recipes match your search.',
                          key: const Key('planner_picker_empty'),
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      )
                    : ListView.builder(
                        key: const Key('planner_picker_list'),
                        shrinkWrap: true,
                        padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
                        itemCount: filtered.length,
                        itemBuilder: (context, index) {
                          final recipe = filtered[index];
                          final selected =
                              recipe.id == widget.currentRecipeId;
                          return ListTile(
                            key: ValueKey<String>(
                              'planner_pick_${recipe.id}',
                            ),
                            leading: RecipeImage(
                              assetPath: recipe.image,
                              width: 52,
                              height: 44,
                              borderRadius: BorderRadius.circular(10),
                              semanticLabel: '${recipe.name} illustration',
                            ),
                            title: Text(
                              recipe.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            subtitle: Text(recipe.region),
                            trailing: selected
                                ? Icon(
                                    Icons.check_circle_rounded,
                                    color: scheme.primary,
                                  )
                                : null,
                            onTap: () =>
                                Navigator.of(context).pop(recipe.id),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
