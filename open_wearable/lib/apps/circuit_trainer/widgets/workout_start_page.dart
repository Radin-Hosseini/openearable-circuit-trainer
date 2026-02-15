// Circuit Trainer: Workout Start Page.
//
// Part of the Circuit Trainer module. This file contains page-level UI and user flow widgets.
import 'package:flutter/material.dart';
import 'package:flutter_platform_widgets/flutter_platform_widgets.dart';
import 'package:open_earable_flutter/open_earable_flutter.dart';
import 'package:open_wearable/apps/circuit_trainer/model/circuit_config.dart';
import 'package:open_wearable/apps/circuit_trainer/model/exercise_type.dart';
import 'package:open_wearable/apps/circuit_trainer/model/circuit_config_repository.dart';
import 'package:open_wearable/apps/circuit_trainer/model/workout_goals_repository.dart';
import 'package:open_wearable/apps/circuit_trainer/model/workout_history_repository.dart';
import 'package:open_wearable/apps/circuit_trainer/model/workout_record.dart';
import 'package:open_wearable/apps/circuit_trainer/widgets/circuit_training_page.dart';
import 'package:open_wearable/apps/circuit_trainer/widgets/shared/circuit_section_label.dart';
import 'package:open_wearable/apps/circuit_trainer/widgets/shared/goal_progress_row.dart';
import 'package:open_wearable/view_models/sensor_configuration_provider.dart';

class WorkoutStartPage extends StatefulWidget {
  final Wearable wearable;
  final SensorConfigurationProvider sensorConfigProvider;
  final VoidCallback? onRefresh;
  final VoidCallback? onEdit;
  final Object? refreshKey;

  const WorkoutStartPage({
    super.key,
    required this.wearable,
    required this.sensorConfigProvider,
    this.onRefresh,
    this.onEdit,
    this.refreshKey,
  });

  @override
  State<WorkoutStartPage> createState() => _WorkoutStartPageState();
}

class _WorkoutStartPageState extends State<WorkoutStartPage> {
  CircuitConfig _config = const CircuitConfig();
  List<WorkoutRecord> _workouts = [];
  Map<String, int> _dailyGoals = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant WorkoutStartPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshKey != widget.refreshKey) {
      _load();
    }
  }

  Future<void> _load() async {
    final config = await CircuitConfigRepository.loadConfig();
    final workouts = await WorkoutHistoryRepository.loadWorkouts();
    final dailyGoals = await WorkoutGoalsRepository.loadDailyGoals();
    if (mounted) {
      setState(() {
        _config = config;
        _workouts = workouts;
        _dailyGoals = dailyGoals;
      });
    }
  }

  void _startWorkout() async {
    final config = await CircuitConfigRepository.loadConfig();
    if (!mounted) return;
    if (!config.isValid) return;
    await Navigator.push(
      context,
      platformPageRoute(
        context: context,
        builder: (context) => CircuitTrainingPage(
          wearable: widget.wearable,
          sensorConfigProvider: widget.sensorConfigProvider,
          config: config,
        ),
      ),
    );
    if (mounted) {
      _load();
      widget.onRefresh?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final enabled = _config.enabledExercises;

    const cardRadius = 16.0;
    const cardPadding = 16.0;

    return RefreshIndicator(
      onRefresh: _load,
      child: SingleChildScrollView(
        physics: const ClampingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            CircuitSectionLabel(text: 'My Plan', icon: Icons.list_alt),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(cardPadding),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    theme.colorScheme.primary.withValues(alpha: 0.9),
                    theme.colorScheme.tertiary.withValues(alpha: 0.9),
                  ],
                ),
                borderRadius: BorderRadius.circular(cardRadius),
                border: Border.all(
                  color: theme.colorScheme.primary.withValues(alpha: 0.2),
                  width: 1,
                ),
                boxShadow: [
                  BoxShadow(
                    color: theme.colorScheme.shadow.withValues(alpha: 0.15),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${_config.sets} Sets',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: theme.colorScheme.onPrimary,
                        ),
                      ),
                      Tooltip(
                        message: 'Edit plan',
                        child: Material(
                          color: Colors.transparent,
                          borderRadius: BorderRadius.circular(12),
                          child: InkWell(
                            onTap: widget.onEdit,
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                border: Border.all(
                                  color: theme.colorScheme.onPrimary
                                      .withValues(alpha: 0.8),
                                  width: 2,
                                ),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.settings,
                                    color: theme.colorScheme.onPrimary,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    'Edit',
                                    style: theme.textTheme.labelLarge?.copyWith(
                                      fontWeight: FontWeight.w600,
                                      color: theme.colorScheme.onPrimary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  ...enabled.asMap().entries.map((entry) {
                    final i = entry.key;
                    final ex = entry.value;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Row(
                        children: [
                          Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              color: theme.colorScheme.onPrimary
                                  .withValues(alpha: 0.25),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              '${i + 1}',
                              style: theme.textTheme.labelLarge?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: theme.colorScheme.onPrimary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              ex.type.displayName,
                              style: theme.textTheme.bodyLarge?.copyWith(
                                fontWeight: FontWeight.w600,
                                color: theme.colorScheme.onPrimary,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.onPrimary
                                  .withValues(alpha: 0.25),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              '${ex.reps} Reps',
                              style: theme.textTheme.labelMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                                color: theme.colorScheme.onPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              height: 56,
              child: ElevatedButton(
                onPressed: _config.isValid ? _startWorkout : null,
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
                    Icon(Icons.play_arrow, size: 24),
                    SizedBox(width: 8),
                    Text('Start Workout'),
                  ],
                ),
              ),
            ),
            if (_dailyGoals.isNotEmpty) ...[
              const SizedBox(height: 24),
              CircuitSectionLabel(text: 'Daily Goals', icon: Icons.flag),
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
                  children: _dailyGoals.entries
                      .map(
                        (e) => GoalProgressRow(
                          exercise: e.key,
                          target: e.value,
                          current: repsPerExerciseToday(_workouts)[e.key] ?? 0,
                        ),
                      )
                      .toList(),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
