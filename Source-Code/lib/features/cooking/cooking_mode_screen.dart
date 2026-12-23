import 'package:material_ui/material_ui.dart';

import '../../models/recipe.dart';
import '../../services/cookiva_scope.dart';
import '../../services/cooking_timer_controller.dart';
import '../../widgets/empty_state_view.dart';

/// Pushes Guided Cooking Mode for [recipe] onto the root navigator.
Future<void> openCookingMode(BuildContext context, Recipe recipe) {
  return Navigator.of(context, rootNavigator: true).push(
    MaterialPageRoute<void>(
      builder: (_) => CookingModeScreen(recipeId: recipe.id),
    ),
  );
}

/// Guided Cooking Mode: one instruction at a time with per-step countdown
/// timers, manual presets, a custom timer and an in-app alert when a timer
/// finishes. Timers live while the screen is open and need no permissions.
class CookingModeScreen extends StatefulWidget {
  const CookingModeScreen({
    super.key,
    required this.recipeId,
    this.tickInterval = const Duration(seconds: 1),
  });

  final String recipeId;

  /// Tick interval for the countdown timers; injectable for fast tests.
  final Duration tickInterval;

  @override
  State<CookingModeScreen> createState() => _CookingModeScreenState();
}

class _CookingModeScreenState extends State<CookingModeScreen> {
  static const List<int> _presetMinutes = <int>[1, 3, 5, 10];

  final Map<int, CookingTimerController> _timers =
      <int, CookingTimerController>{};
  final Map<int, int> _seenFinishCounts = <int, int>{};
  int _stepIndex = 0;
  int? _finishedAlertStep;

  @override
  void dispose() {
    for (final controller in _timers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  CookingTimerController _timerFor(int step) {
    return _timers.putIfAbsent(step, () {
      final controller = CookingTimerController(tickInterval: widget.tickInterval);
      _seenFinishCounts[step] = controller.finishCount;
      controller.addListener(() => _handleTimerUpdate(step, controller));
      return controller;
    });
  }

  void _handleTimerUpdate(int step, CookingTimerController controller) {
    final seen = _seenFinishCounts[step] ?? 0;
    if (controller.finishCount > seen) {
      _seenFinishCounts[step] = controller.finishCount;
      if (mounted) {
        setState(() => _finishedAlertStep = step);
      }
    }
  }

  Future<void> _openCustomTimer(int step) async {
    final minutes = await showDialog<int>(
      context: context,
      builder: (_) => const _CustomTimerDialog(),
    );
    if (minutes == null || !mounted) return;
    _timerFor(step).start(Duration(minutes: minutes));
  }

  void _goToStep(int step) {
    setState(() => _stepIndex = step);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final state = CookivaScope.of(context);
    final recipe = state.recipeById(widget.recipeId);

    if (recipe == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Guided cooking')),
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

    final steps = recipe.instructions;
    if (steps.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text(recipe.name)),
        body: EmptyStateView(
          icon: Icons.restaurant_menu_rounded,
          title: 'No cooking steps yet',
          message: 'This recipe does not include step-by-step instructions.',
          actionLabel: 'Go back',
          onAction: () => Navigator.of(context).maybePop(),
        ),
      );
    }

    final stepIndex = _stepIndex.clamp(0, steps.length - 1);
    final controller = _timerFor(stepIndex);
    final suggestedMinutes = recipe.timerMinutesForStep(stepIndex);
    final isLastStep = stepIndex == steps.length - 1;
    final alertStep = _finishedAlertStep;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          recipe.name,
          key: const Key('cooking_title'),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        backgroundColor: scheme.surfaceContainerLowest,
        surfaceTintColor: Colors.transparent,
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 780),
            child: Column(
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 6),
                  child: Column(
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: Text(
                              'Guided cooking',
                              key: const Key('cooking_mode_title'),
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          Text(
                            'Step ${stepIndex + 1} of ${steps.length}',
                            key: const Key('cooking_step_counter'),
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: scheme.onSurfaceVariant,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: LinearProgressIndicator(
                          key: const Key('cooking_progress'),
                          value: (stepIndex + 1) / steps.length,
                          minHeight: 7,
                          backgroundColor: scheme.surfaceContainerHighest,
                        ),
                      ),
                    ],
                  ),
                ),
                if (alertStep != null && alertStep >= 0 && alertStep < steps.length)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                    child: Container(
                      key: const Key('cooking_timer_finished_alert'),
                      padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
                      decoration: BoxDecoration(
                        color: scheme.tertiaryContainer,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: scheme.tertiary.withValues(alpha: 0.45),
                        ),
                      ),
                      child: Row(
                        children: <Widget>[
                          Icon(
                            Icons.alarm_on_rounded,
                            color: scheme.onTertiaryContainer,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  'Timer finished — Step ${alertStep + 1}',
                                  key: const Key('cooking_timer_finished_title'),
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    color: scheme.onTertiaryContainer,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                Text(
                                  'Time is up. Check your dish!',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: scheme.onTertiaryContainer,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (alertStep != stepIndex)
                            TextButton(
                              key: const Key('cooking_view_alert_step_button'),
                              onPressed: () => _goToStep(alertStep),
                              child: const Text('View step'),
                            ),
                          IconButton(
                            key: const Key('dismiss_timer_alert'),
                            tooltip: 'Dismiss timer alert',
                            onPressed: () =>
                                setState(() => _finishedAlertStep = null),
                            icon: Icon(
                              Icons.close_rounded,
                              color: scheme.onTertiaryContainer,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                Expanded(
                  child: SingleChildScrollView(
                    key: const Key('cooking_scroll'),
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        SizedBox(
                          height: 42,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: steps.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(width: 8),
                            itemBuilder: (context, index) {
                              final selected = index == stepIndex;
                              final hasTimer = _timers[index]?.hasDuration ?? false;
                              return _StepDot(
                                index: index,
                                selected: selected,
                                hasTimer: hasTimer,
                                onTap: () => _goToStep(index),
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: 12),
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(18),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: <Widget>[
                                    Text(
                                      'Step ${stepIndex + 1}',
                                      style: theme.textTheme.labelLarge
                                          ?.copyWith(
                                        color: scheme.primary,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    if (suggestedMinutes != null)
                                      Container(
                                        key: const Key('step_timer_suggestion'),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: scheme.secondaryContainer,
                                          borderRadius:
                                              BorderRadius.circular(999),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: <Widget>[
                                            Icon(
                                              Icons.timer_outlined,
                                              size: 14,
                                              color:
                                                  scheme.onSecondaryContainer,
                                            ),
                                            const SizedBox(width: 4),
                                            Text(
                                              'Suggested timer: '
                                              '$suggestedMinutes min',
                                              style: theme.textTheme.labelSmall
                                                  ?.copyWith(
                                                color: scheme
                                                    .onSecondaryContainer,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  steps[stepIndex],
                                  key: const Key('cooking_step_instruction'),
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    height: 1.55,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        ListenableBuilder(
                          listenable: controller,
                          builder: (context, _) {
                            return _TimerPanel(
                              controller: controller,
                              suggestedMinutes: suggestedMinutes,
                              presetMinutes: _presetMinutes,
                              onPreset: (minutes) => controller.start(
                                Duration(minutes: minutes),
                              ),
                              onCustom: () => _openCustomTimer(stepIndex),
                            );
                          },
                        ),
                        const SizedBox(height: 14),
                        Card(
                          clipBehavior: Clip.antiAlias,
                          child: ExpansionTile(
                            key: const Key('cooking_ingredients_toggle'),
                            leading: Icon(
                              Icons.egg_alt_outlined,
                              color: scheme.primary,
                            ),
                            title: const Text(
                              'Ingredients for this recipe',
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                            subtitle: Text(
                              '${recipe.ingredients.length} items • serves '
                              '${recipe.servings}',
                            ),
                            childrenPadding: const EdgeInsets.fromLTRB(
                              18,
                              0,
                              18,
                              16,
                            ),
                            children: <Widget>[
                              for (final ingredient in recipe.ingredients)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 6),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: <Widget>[
                                      Padding(
                                        padding: const EdgeInsets.only(top: 7),
                                        child: Container(
                                          width: 5,
                                          height: 5,
                                          decoration: BoxDecoration(
                                            color: scheme.primary,
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Text(
                                          ingredient,
                                          style: theme.textTheme.bodyMedium
                                              ?.copyWith(height: 1.45),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Timers run while Cookiva is open and alert you in '
                          'the app when time is up. Keep the app open while '
                          'cooking.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerLowest,
                    border: Border(
                      top: BorderSide(color: scheme.outlineVariant),
                    ),
                  ),
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        child: OutlinedButton.icon(
                          key: const Key('cooking_prev_button'),
                          onPressed: stepIndex > 0
                              ? () => _goToStep(stepIndex - 1)
                              : null,
                          icon: const Icon(Icons.arrow_back_rounded, size: 18),
                          label: const Text('Previous'),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size.fromHeight(50),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton.icon(
                          key: const Key('cooking_next_button'),
                          onPressed: () {
                            if (isLastStep) {
                              Navigator.of(context).maybePop();
                            } else {
                              _goToStep(stepIndex + 1);
                            }
                          },
                          icon: Icon(
                            isLastStep
                                ? Icons.check_rounded
                                : Icons.arrow_forward_rounded,
                            size: 18,
                          ),
                          label: Text(isLastStep ? 'Finish' : 'Next step'),
                          style: FilledButton.styleFrom(
                            minimumSize: const Size.fromHeight(50),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StepDot extends StatelessWidget {
  const _StepDot({
    required this.index,
    required this.selected,
    required this.hasTimer,
    required this.onTap,
  });

  final int index;
  final bool selected;
  final bool hasTimer;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: selected ? scheme.primary : scheme.surfaceContainerHigh,
      shape: const CircleBorder(),
      child: InkWell(
        key: ValueKey<String>('cooking_step_$index'),
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 42,
          height: 42,
          child: Stack(
            alignment: Alignment.center,
            children: <Widget>[
              Text(
                '${index + 1}',
                style: TextStyle(
                  color: selected ? scheme.onPrimary : scheme.onSurface,
                  fontWeight: FontWeight.w800,
                ),
              ),
              if (hasTimer)
                Positioned(
                  right: 6,
                  bottom: 6,
                  child: Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: selected ? scheme.onPrimary : scheme.primary,
                      shape: BoxShape.circle,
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

class _TimerPanel extends StatelessWidget {
  const _TimerPanel({
    required this.controller,
    required this.suggestedMinutes,
    required this.presetMinutes,
    required this.onPreset,
    required this.onCustom,
  });

  final CookingTimerController controller;
  final int? suggestedMinutes;
  final List<int> presetMinutes;
  final ValueChanged<int> onPreset;
  final VoidCallback onCustom;

  String get _statusLabel => switch (controller.status) {
        CookingTimerStatus.idle => 'No timer running',
        CookingTimerStatus.running => 'Running',
        CookingTimerStatus.paused => 'Paused',
        CookingTimerStatus.finished => "Time's up",
      };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final hasDuration = controller.hasDuration;

    return Container(
      key: const Key('cooking_timer_panel'),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(Icons.timer_outlined, size: 20, color: scheme.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Step timer',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Text(
                _statusLabel,
                key: const Key('timer_status_label'),
                style: theme.textTheme.labelMedium?.copyWith(
                  color: controller.isFinished
                      ? scheme.tertiary
                      : scheme.onSurfaceVariant,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          if (!hasDuration) ...<Widget>[
            const SizedBox(height: 12),
            if (suggestedMinutes != null) ...<Widget>[
              SizedBox(
                width: double.infinity,
                child: FilledButton.tonalIcon(
                  key: const Key('timer_suggested_button'),
                  onPressed: () =>
                      controller.start(Duration(minutes: suggestedMinutes!)),
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: Text('Start suggested timer ($suggestedMinutes min)'),
                ),
              ),
              const SizedBox(height: 12),
            ],
            Text(
              'Or set a manual timer',
              style: theme.textTheme.labelMedium?.copyWith(
                color: scheme.onSurfaceVariant,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                for (final minutes in presetMinutes)
                  OutlinedButton(
                    key: ValueKey<String>('timer_preset_$minutes'),
                    onPressed: () => onPreset(minutes),
                    child: Text('$minutes min'),
                  ),
                OutlinedButton.icon(
                  key: const Key('timer_custom_button'),
                  onPressed: onCustom,
                  icon: const Icon(Icons.edit_calendar_outlined, size: 17),
                  label: const Text('Custom'),
                ),
              ],
            ),
          ] else ...<Widget>[
            const SizedBox(height: 12),
            Center(
              child: Text(
                controller.formattedRemaining,
                key: const Key('timer_countdown_text'),
                style: theme.textTheme.displaySmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: controller.isFinished
                      ? scheme.tertiary
                      : scheme.onSurface,
                  letterSpacing: 1,
                ),
              ),
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                key: const Key('timer_progress'),
                value: controller.remainingFraction,
                minHeight: 8,
                backgroundColor: scheme.surfaceContainerHighest,
              ),
            ),
            if (controller.isFinished) ...<Widget>[
              const SizedBox(height: 12),
              Container(
                key: const Key('timer_finished_panel'),
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: scheme.tertiaryContainer,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: <Widget>[
                    Icon(
                      Icons.alarm_on_rounded,
                      color: scheme.onTertiaryContainer,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        "Time's up for this step!",
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: scheme.onTertiaryContainer,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                if (controller.isRunning)
                  OutlinedButton.icon(
                    key: const Key('timer_pause_button'),
                    onPressed: controller.pause,
                    icon: const Icon(Icons.pause_rounded, size: 18),
                    label: const Text('Pause'),
                  ),
                if (controller.isPaused)
                  FilledButton.icon(
                    key: const Key('timer_resume_button'),
                    onPressed: controller.resume,
                    icon: const Icon(Icons.play_arrow_rounded, size: 18),
                    label: const Text('Resume'),
                  ),
                if (controller.status == CookingTimerStatus.idle ||
                    controller.isFinished)
                  FilledButton.icon(
                    key: const Key('timer_start_button'),
                    onPressed: () => controller.start(),
                    icon: Icon(
                      controller.isFinished
                          ? Icons.replay_rounded
                          : Icons.play_arrow_rounded,
                      size: 18,
                    ),
                    label: Text(controller.isFinished ? 'Restart' : 'Start'),
                  ),
                if (controller.status != CookingTimerStatus.idle)
                  OutlinedButton.icon(
                    key: const Key('timer_reset_button'),
                    onPressed: controller.reset,
                    icon: const Icon(Icons.restart_alt_rounded, size: 18),
                    label: const Text('Reset'),
                  ),
                OutlinedButton.icon(
                  key: const Key('timer_clear_button'),
                  onPressed: controller.clear,
                  icon: const Icon(Icons.close_rounded, size: 18),
                  label: const Text('Change timer'),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _CustomTimerDialog extends StatefulWidget {
  const _CustomTimerDialog();

  @override
  State<_CustomTimerDialog> createState() => _CustomTimerDialogState();
}

class _CustomTimerDialogState extends State<_CustomTimerDialog> {
  final TextEditingController _controller = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final minutes = int.tryParse(_controller.text.trim());
    if (minutes == null || minutes < 1 || minutes > 180) {
      setState(() => _error = 'Enter a whole number from 1 to 180.');
      return;
    }
    Navigator.of(context).pop(minutes);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Custom timer'),
      content: TextField(
        key: const Key('timer_custom_minutes_field'),
        controller: _controller,
        keyboardType: TextInputType.number,
        autofocus: true,
        onSubmitted: (_) => _submit(),
        decoration: InputDecoration(
          labelText: 'Minutes',
          hintText: 'e.g. 7',
          errorText: _error,
        ),
      ),
      actions: <Widget>[
        TextButton(
          key: const Key('timer_custom_cancel'),
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: const Key('timer_custom_start'),
          onPressed: _submit,
          child: const Text('Start timer'),
        ),
      ],
    );
  }
}
