// Circuit Trainer: Goals Page.
//
// Part of the Circuit Trainer module. This file contains page-level UI and user flow widgets.
import 'package:flutter/material.dart';
import 'package:open_wearable/apps/circuit_trainer/model/workout_goals_repository.dart';
import 'package:open_wearable/apps/circuit_trainer/model/workout_history_repository.dart';
import 'package:open_wearable/apps/circuit_trainer/model/workout_record.dart';
import 'package:open_wearable/apps/circuit_trainer/widgets/goals_bottom_sheet.dart';
import 'package:open_wearable/apps/circuit_trainer/widgets/shared/circuit_section_label.dart';
import 'package:open_wearable/apps/circuit_trainer/widgets/shared/goal_progress_row.dart';

class GoalsPage extends StatefulWidget {
  final Object? refreshKey;
  final VoidCallback? onRefresh;

  const GoalsPage({super.key, this.refreshKey, this.onRefresh});

  @override
  State<GoalsPage> createState() => _GoalsPageState();
}

class _GoalsPageState extends State<GoalsPage> {
  List<WorkoutRecord> _workouts = [];
  Map<String, int> _dailyGoals = {};
  Map<String, int> _weeklyGoals = {};
  Map<String, int> _monthlyGoals = {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant GoalsPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshKey != widget.refreshKey) {
      _load();
    }
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final workouts = await WorkoutHistoryRepository.loadWorkouts();
    final daily = await WorkoutGoalsRepository.loadDailyGoals();
    final weekly = await WorkoutGoalsRepository.loadWeeklyGoals();
    final monthly = await WorkoutGoalsRepository.loadMonthlyGoals();
    if (mounted) {
      setState(() {
        _workouts = workouts;
        _dailyGoals = daily;
        _weeklyGoals = weekly;
        _monthlyGoals = monthly;
        _loading = false;
      });
    }
  }

  Map<String, int> get _dailyReps => repsPerExerciseToday(_workouts);
  Map<String, int> get _weeklyReps => repsPerExerciseThisWeek(_workouts);
  Map<String, int> get _monthlyReps => repsPerExerciseThisMonth(_workouts);

  bool get _hasAnyGoals =>
      _dailyGoals.isNotEmpty ||
      _weeklyGoals.isNotEmpty ||
      _monthlyGoals.isNotEmpty;

  void _openGoalsSheet() async {
    await GoalsBottomSheet.show(
      context,
      initialDaily: _dailyGoals,
      initialWeekly: _weeklyGoals,
      initialMonthly: _monthlyGoals,
      onSaved: () {
        _load();
        widget.onRefresh?.call();
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dailyReps = _dailyReps;
    final weeklyReps = _weeklyReps;
    final monthlyReps = _monthlyReps;

    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    const cardRadius = 16.0;
    const cardPadding = 16.0;

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        children: [
          if (_hasAnyGoals) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                CircuitSectionLabel(text: 'My Goals', icon: Icons.flag),
                IconButton(
                  onPressed: _openGoalsSheet,
                  icon: const Icon(Icons.edit),
                  tooltip: 'Edit',
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (_dailyGoals.isNotEmpty) ...[
              CircuitSectionLabel(text: 'Daily', icon: Icons.today),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(cardPadding),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(cardRadius),
                  border: Border.all(
                    color: theme.colorScheme.primary.withValues(alpha: 0.2),
                    width: 1,
                  ),
                ),
                child: Column(
                  children: _dailyGoals.entries
                      .map(
                        (e) => GoalProgressRow(
                          exercise: e.key,
                          target: e.value,
                          current: dailyReps[e.key] ?? 0,
                        ),
                      )
                      .toList(),
                ),
              ),
              const SizedBox(height: 24),
            ],
            if (_weeklyGoals.isNotEmpty) ...[
              CircuitSectionLabel(text: 'Weekly', icon: Icons.date_range),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(cardPadding),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(cardRadius),
                  border: Border.all(
                    color: theme.colorScheme.tertiary.withValues(alpha: 0.2),
                    width: 1,
                  ),
                ),
                child: Column(
                  children: _weeklyGoals.entries
                      .map(
                        (e) => GoalProgressRow(
                          exercise: e.key,
                          target: e.value,
                          current: weeklyReps[e.key] ?? 0,
                        ),
                      )
                      .toList(),
                ),
              ),
              const SizedBox(height: 24),
            ],
            if (_monthlyGoals.isNotEmpty) ...[
              CircuitSectionLabel(text: 'Monthly', icon: Icons.calendar_month),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(cardPadding),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(cardRadius),
                  border: Border.all(
                    color:
                        theme.colorScheme.outlineVariant.withValues(alpha: 0.6),
                    width: 1,
                  ),
                ),
                child: Column(
                  children: _monthlyGoals.entries
                      .map(
                        (e) => GoalProgressRow(
                          exercise: e.key,
                          target: e.value,
                          current: monthlyReps[e.key] ?? 0,
                        ),
                      )
                      .toList(),
                ),
              ),
            ],
          ] else ...[
            CircuitSectionLabel(text: 'My Goals', icon: Icons.flag),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(cardPadding),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(cardRadius),
                border: Border.all(
                  color:
                      theme.colorScheme.outlineVariant.withValues(alpha: 0.6),
                  width: 1,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.info_outline,
                          size: 20, color: theme.colorScheme.onSurfaceVariant),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Set daily, weekly or monthly rep targets per exercise.',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 56,
                    child: ElevatedButton(
                      onPressed: _openGoalsSheet,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: theme.colorScheme.primary,
                        foregroundColor: theme.colorScheme.onPrimary,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(cardRadius),
                        ),
                        textStyle: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.flag, size: 24),
                          SizedBox(width: 8),
                          Text('Set Goals'),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
