// Circuit Trainer: Goals Bottom Sheet.
//
// Part of the Circuit Trainer module. This file contains page-level UI and user flow widgets.
import 'package:flutter/material.dart';
import 'package:open_wearable/apps/circuit_trainer/model/exercise_type.dart';
import 'package:open_wearable/apps/circuit_trainer/model/workout_goals_repository.dart';
import 'package:open_wearable/apps/circuit_trainer/widgets/shared/circuit_number_stepper.dart';

/// Bottom sheet for editing daily, weekly, and monthly repetition goals.
class GoalsBottomSheet extends StatefulWidget {
  /// Initial daily goals keyed by exercise display name.
  final Map<String, int> initialDaily;

  /// Initial weekly goals keyed by exercise display name.
  final Map<String, int> initialWeekly;

  /// Initial monthly goals keyed by exercise display name.
  final Map<String, int> initialMonthly;

  /// Callback invoked after successful persistence.
  final VoidCallback onSaved;

  const GoalsBottomSheet({
    super.key,
    required this.initialDaily,
    required this.initialWeekly,
    required this.initialMonthly,
    required this.onSaved,
  });

  /// Opens the goals editor bottom sheet.
  static Future<void> show(
    BuildContext context, {
    required Map<String, int> initialDaily,
    required Map<String, int> initialWeekly,
    required Map<String, int> initialMonthly,
    required VoidCallback onSaved,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => GoalsBottomSheet(
        initialDaily: Map.from(initialDaily),
        initialWeekly: Map.from(initialWeekly),
        initialMonthly: Map.from(initialMonthly),
        onSaved: onSaved,
      ),
    );
  }

  @override
  State<GoalsBottomSheet> createState() => _GoalsBottomSheetState();
}

class _GoalsBottomSheetState extends State<GoalsBottomSheet> {
  late Map<String, int> _daily;
  late Map<String, int> _weekly;
  late Map<String, int> _monthly;

  @override
  void initState() {
    super.initState();
    _daily = Map.from(widget.initialDaily);
    _weekly = Map.from(widget.initialWeekly);
    _monthly = Map.from(widget.initialMonthly);
  }

  void _save() async {
    await WorkoutGoalsRepository.saveDailyGoals(_daily);
    await WorkoutGoalsRepository.saveWeeklyGoals(_weekly);
    await WorkoutGoalsRepository.saveMonthlyGoals(_monthly);
    widget.onSaved();
    if (mounted) Navigator.of(context).pop();
  }

  Widget _buildSection(
    ThemeData theme,
    String title,
    Map<String, int> goals,
    void Function(String, int) onChanged,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w600,
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 12),
        ...ExerciseType.values.map((t) {
          final name = t.displayName;
          final value = goals[name] ?? 0;
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    name,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                ),
                CircuitNumberStepper(
                  value: value,
                  min: 0,
                  max: 999,
                  compact: true,
                  onChanged: (v) => onChanged(name, v),
                ),
              ],
            ),
          );
        }),
        const SizedBox(height: 20),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLowest,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(top: 12, bottom: 8),
              decoration: BoxDecoration(
                color: theme.colorScheme.outline.withValues(alpha: 0.4),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Goals',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  TextButton(
                    onPressed: _save,
                    child: const Text('Save'),
                  ),
                ],
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildSection(
                      theme,
                      'Daily',
                      _daily,
                      (name, v) => setState(() => _daily[name] = v),
                    ),
                    _buildSection(
                      theme,
                      'Weekly',
                      _weekly,
                      (name, v) => setState(() => _weekly[name] = v),
                    ),
                    _buildSection(
                      theme,
                      'Monthly',
                      _monthly,
                      (name, v) => setState(() => _monthly[name] = v),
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
