// Circuit Trainer: Workout History Page.
//
// Part of the Circuit Trainer module. This file contains page-level UI and user flow widgets.
import 'package:flutter/material.dart';
import 'package:open_wearable/apps/circuit_trainer/model/workout_goals_repository.dart';
import 'package:open_wearable/apps/circuit_trainer/model/workout_history_repository.dart';
import 'package:open_wearable/apps/circuit_trainer/model/workout_record.dart';
import 'package:open_wearable/apps/circuit_trainer/widgets/shared/circuit_section_label.dart';
import 'package:open_wearable/apps/circuit_trainer/widgets/shared/circuit_styled_card.dart';
import 'package:open_wearable/apps/circuit_trainer/widgets/shared/history_mini_chip.dart';
import 'package:open_wearable/apps/circuit_trainer/widgets/shared/history_overview_card.dart';
import 'package:open_wearable/apps/circuit_trainer/widgets/shared/history_stat_pill.dart';

class WorkoutHistoryPage extends StatefulWidget {
  final VoidCallback? onRefresh;

  const WorkoutHistoryPage({super.key, this.onRefresh});

  @override
  State<WorkoutHistoryPage> createState() => _WorkoutHistoryPageState();
}

class _WorkoutHistoryPageState extends State<WorkoutHistoryPage> {
  List<WorkoutRecord> _workouts = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final workouts = await WorkoutHistoryRepository.loadWorkouts();
    if (mounted) {
      setState(() {
        _workouts = workouts;
        _loading = false;
      });
    }
  }

  List<WorkoutRecord> get _todayWorkouts {
    final now = DateTime.now();
    return _workouts
        .where(
          (w) =>
              w.timestamp.year == now.year &&
              w.timestamp.month == now.month &&
              w.timestamp.day == now.day,
        )
        .toList();
  }

  List<WorkoutRecord> get _thisWeekWorkouts {
    final now = DateTime.now();
    final mon = now.subtract(Duration(days: now.weekday - 1));
    final monDate = DateTime(mon.year, mon.month, mon.day);
    final sun = monDate.add(const Duration(days: 6));
    return _workouts.where((w) {
      final d = DateTime(w.timestamp.year, w.timestamp.month, w.timestamp.day);
      return !d.isBefore(monDate) && !d.isAfter(sun);
    }).toList();
  }

  List<WorkoutRecord> get _lastWeekWorkouts {
    final now = DateTime.now();
    final mon = now.subtract(Duration(days: now.weekday - 1));
    final monDate = DateTime(mon.year, mon.month, mon.day);
    final lastMon = monDate.subtract(const Duration(days: 7));
    final lastSun = lastMon.add(const Duration(days: 6));
    return _workouts.where((w) {
      final d = DateTime(w.timestamp.year, w.timestamp.month, w.timestamp.day);
      return !d.isBefore(lastMon) && !d.isAfter(lastSun);
    }).toList();
  }

  List<WorkoutRecord> get _thisMonthWorkouts {
    final now = DateTime.now();
    return _workouts
        .where(
          (w) => w.timestamp.year == now.year && w.timestamp.month == now.month,
        )
        .toList();
  }

  /// -1 = down, 0 = same, 1 = up (vs last week)
  int get _weekTrend {
    final thisWeek = _thisWeekWorkouts;
    final lastWeek = _lastWeekWorkouts;
    final thisReps = thisWeek.fold<int>(0, (s, w) => s + w.totalReps);
    final lastReps = lastWeek.fold<int>(0, (s, w) => s + w.totalReps);
    if (thisReps > lastReps) return 1;
    if (thisReps < lastReps) return -1;
    return 0;
  }

  WorkoutRecord? get _lastWorkout =>
      _workouts.isNotEmpty ? _workouts.first : null;

  int get _streak => WorkoutHistoryRepository.computeStreak(_workouts);

  int get _personalBest {
    if (_workouts.isEmpty) return 0;
    return _workouts.map((w) => w.totalReps).reduce((a, b) => a > b ? a : b);
  }

  /// For last 7 days: true if workout that day
  List<bool> get _last7DaysActivity {
    final now = DateTime.now();
    final dates = _workouts
        .map((w) =>
            DateTime(w.timestamp.year, w.timestamp.month, w.timestamp.day))
        .toSet();
    return List.generate(7, (i) {
      final d = now.subtract(Duration(days: 6 - i));
      final day = DateTime(d.year, d.month, d.day);
      return dates.contains(day);
    });
  }

  String _formatDate(DateTime dt) {
    final y = dt.year;
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final today = _todayWorkouts;
    final last = _lastWorkout;
    final todayReps = repsPerExerciseToday(_workouts);
    final todayTotal = todayReps.values.fold<int>(0, (a, b) => a + b);

    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    final cardRadius = 16.0;
    final cardPadding = 16.0;

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        children: [
          // ─── Section: Overview ───
          CircuitSectionLabel(text: 'Overview', icon: Icons.dashboard),
          const SizedBox(height: 8),
          Container(
            padding: EdgeInsets.all(cardPadding),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(cardRadius),
              border: Border.all(
                color: theme.colorScheme.outlineVariant.withValues(alpha: 0.6),
                width: 1,
              ),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: HistoryStatPill(
                        icon: Icons.local_fire_department,
                        value: '$_streak',
                        label: 'Streak',
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: HistoryStatPill(
                        icon: Icons.emoji_events,
                        value: '$_personalBest',
                        label: 'Best',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.calendar_today,
                            size: 14,
                            color: theme.colorScheme.onSurfaceVariant),
                        const SizedBox(width: 6),
                        Text(
                          'Last 7 days',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                    Row(
                      children: _last7DaysActivity
                          .map((active) => Padding(
                                padding: const EdgeInsets.only(left: 6),
                                child: Container(
                                  width: 18,
                                  height: 18,
                                  decoration: BoxDecoration(
                                    color: active
                                        ? theme.colorScheme.primary
                                        : theme.colorScheme
                                            .surfaceContainerHighest,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              ))
                          .toList(),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),
          CircuitSectionLabel(text: 'Today', icon: Icons.today),
          const SizedBox(height: 8),
          CircuitStyledCard(
            color: theme.colorScheme.primaryContainer,
            radius: cardRadius,
            padding: cardPadding,
            border: Border.all(
              color: theme.colorScheme.primary.withValues(alpha: 0.25),
              width: 1,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.today,
                    color: theme.colorScheme.onPrimaryContainer, size: 24),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (today.isEmpty)
                        Text(
                          'No workout yet',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: theme.colorScheme.onPrimaryContainer,
                          ),
                        )
                      else ...[
                        Text(
                          '${today.length} Workout${today.length > 1 ? 's' : ''} · $todayTotal Reps',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: theme.colorScheme.onPrimaryContainer,
                          ),
                        ),
                        if (todayReps.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: todayReps.entries
                                .map(
                                  (e) => HistoryMiniChip(
                                    backgroundColor: theme
                                        .colorScheme.onPrimaryContainer
                                        .withValues(alpha: 0.25),
                                    foregroundColor:
                                        theme.colorScheme.onPrimaryContainer,
                                    text: '${e.key}: ${e.value}',
                                  ),
                                )
                                .toList(),
                          ),
                        ],
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),
          CircuitSectionLabel(text: 'Period', icon: Icons.date_range),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: HistoryOverviewCard(
                  label: 'This week',
                  value: '${_thisWeekWorkouts.length}',
                  unit: 'Workouts',
                  reps:
                      _thisWeekWorkouts.fold<int>(0, (s, w) => s + w.totalReps),
                  trend: _weekTrend,
                  radius: cardRadius,
                  padding: cardPadding,
                  icon: Icons.calendar_view_week,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: HistoryOverviewCard(
                  label: 'This month',
                  value: '${_thisMonthWorkouts.length}',
                  unit: 'Workouts',
                  reps: _thisMonthWorkouts.fold<int>(
                      0, (s, w) => s + w.totalReps),
                  radius: cardRadius,
                  padding: cardPadding,
                  icon: Icons.calendar_month,
                ),
              ),
            ],
          ),

          const SizedBox(height: 24),
          CircuitSectionLabel(text: 'Last Workout', icon: Icons.fitness_center),
          const SizedBox(height: 8),
          CircuitStyledCard(
            color: theme.colorScheme.surfaceContainerLow,
            radius: cardRadius,
            padding: cardPadding,
            border: Border.all(
              color: theme.colorScheme.tertiary.withValues(alpha: 0.2),
              width: 1,
            ),
            child: last == null
                ? Row(
                    children: [
                      Icon(Icons.fitness_center,
                          color: theme.colorScheme.onSurfaceVariant
                              .withValues(alpha: 0.5),
                          size: 24),
                      const SizedBox(width: 14),
                      Text(
                        'No workouts yet',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  )
                : Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.fitness_center,
                          color: theme.colorScheme.primary, size: 24),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _formatDate(last.timestamp),
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                                color: theme.colorScheme.onSurface,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                HistoryMiniChip(
                                  backgroundColor:
                                      theme.colorScheme.surfaceContainerHighest,
                                  foregroundColor: theme.colorScheme.onSurface,
                                  text: last.formattedDuration,
                                ),
                                const SizedBox(width: 8),
                                HistoryMiniChip(
                                  backgroundColor:
                                      theme.colorScheme.surfaceContainerHighest,
                                  foregroundColor: theme.colorScheme.onSurface,
                                  text: '${last.totalReps} Reps',
                                ),
                              ],
                            ),
                            if (last.repsPerExercise.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 6,
                                runSpacing: 4,
                                children: last.repsPerExercise.entries
                                    .map(
                                      (e) => HistoryMiniChip(
                                        backgroundColor: theme.colorScheme
                                            .surfaceContainerHighest,
                                        foregroundColor:
                                            theme.colorScheme.onSurfaceVariant,
                                        text: '${e.key}: ${e.value}',
                                      ),
                                    )
                                    .toList(),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
          ),
          const SizedBox(height: 32),
          Center(
            child: TextButton.icon(
              onPressed: _confirmReset,
              icon: const Icon(Icons.restart_alt, size: 18),
              label: const Text('Reset all data'),
              style: TextButton.styleFrom(
                foregroundColor: theme.colorScheme.error,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmReset() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reset all data?'),
        content: const Text(
          'This will delete all workouts, goals and personal records. This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
            ),
            child: const Text('Reset'),
          ),
        ],
      ),
    );
    if (confirm == true && mounted) {
      await WorkoutHistoryRepository.clearAll();
      await WorkoutGoalsRepository.clearAll();
      if (mounted) {
        _load();
        widget.onRefresh?.call();
      }
    }
  }
}
