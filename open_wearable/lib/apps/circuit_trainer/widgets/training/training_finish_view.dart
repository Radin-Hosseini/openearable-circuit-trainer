// Circuit Trainer: Training Finish View.
//
// Part of the Circuit Trainer module. This file contains training-phase UI components.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_platform_widgets/flutter_platform_widgets.dart';

import 'package:open_wearable/apps/circuit_trainer/model/circuit_config.dart';
import 'package:open_wearable/apps/circuit_trainer/model/exercise_type.dart';
import 'package:open_wearable/apps/circuit_trainer/model/workout_summary.dart';
import 'package:open_wearable/apps/circuit_trainer/widgets/circuit_training_page.dart';
import 'package:open_wearable/apps/circuit_trainer/widgets/shared/training_layout.dart';
import 'package:open_earable_flutter/open_earable_flutter.dart';
import 'package:open_wearable/view_models/sensor_configuration_provider.dart';

class TrainingFinishView extends StatelessWidget {
  final WorkoutSummary summary;
  final bool isNewPersonalBest;
  final Wearable wearable;
  final SensorConfigurationProvider sensorConfigProvider;
  final CircuitConfig config;

  const TrainingFinishView({
    super.key,
    required this.summary,
    required this.isNewPersonalBest,
    required this.wearable,
    required this.sensorConfigProvider,
    required this.config,
  });

  String _formatDuration(Duration d) {
    final m = d.inMinutes;
    final s = d.inSeconds % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.colorScheme.surfaceContainerLowest,
      appBar: AppBar(
        title: const Text('Workout Complete'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
        scrolledUnderElevation: 0,
        systemOverlayStyle: SystemUiOverlayStyle.dark,
      ),
      body: Container(
        color: theme.colorScheme.surfaceContainerLowest,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(
                horizontal: TrainingLayout.paddingPage),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: TrainingLayout.spacingMd),
                Text(
                  'Summary',
                  style: theme.textTheme.headlineMedium?.copyWith(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
                if (isNewPersonalBest) _buildPersonalBestBanner(theme),
                const SizedBox(height: TrainingLayout.spacingMd),
                _buildSummaryCard(theme),
                if (summary.repsPerExercise.isNotEmpty)
                  _buildPerExerciseCard(theme),
                const Spacer(),
                _buildActionButtons(context, theme),
                const SizedBox(height: TrainingLayout.spacingMd),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPersonalBestBanner(ThemeData theme) {
    return Column(
      children: [
        const SizedBox(height: TrainingLayout.spacingMd),
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: TrainingLayout.spacingMd,
            vertical: TrainingLayout.spacingSm,
          ),
          decoration: BoxDecoration(
            color: theme.colorScheme.primaryContainer,
            borderRadius: BorderRadius.circular(TrainingLayout.radiusSm),
            border: Border.all(color: theme.colorScheme.primary),
          ),
          child: Row(
            children: [
              Text('🏆', style: theme.textTheme.headlineSmall),
              const SizedBox(width: TrainingLayout.spacingSm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'NEW PERSONAL BEST!',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: theme.colorScheme.onPrimaryContainer,
                      ),
                    ),
                    Text(
                      '${summary.totalReps} reps',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSummaryCard(ThemeData theme) {
    return Card(
      elevation: 0,
      color: theme.colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(TrainingLayout.radiusSm),
      ),
      child: Padding(
        padding: const EdgeInsets.all(TrainingLayout.spacingMd),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _summaryRow(
                theme, 'Total time', _formatDuration(summary.totalTime)),
            _summaryRow(theme, 'Total reps', '${summary.totalReps}'),
            _summaryRow(theme, 'Sets',
                '${summary.setsCompleted} / ${summary.totalSets}'),
          ],
        ),
      ),
    );
  }

  Widget _buildPerExerciseCard(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: TrainingLayout.spacingMd),
        Text(
          'Per exercise',
          style: theme.textTheme.titleLarge?.copyWith(
            fontSize: 22,
            fontWeight: FontWeight.w600,
            color: theme.colorScheme.onSurface,
          ),
        ),
        const SizedBox(height: TrainingLayout.spacingXs),
        Card(
          elevation: 0,
          color: theme.colorScheme.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(TrainingLayout.radiusSm),
          ),
          child: Padding(
            padding: const EdgeInsets.all(TrainingLayout.spacingMd),
            child: Column(
              children: summary.repsPerExercise
                  .map(
                    (e) => Padding(
                      padding: const EdgeInsets.only(
                          bottom: TrainingLayout.spacingSm),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            e.type.displayName,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontSize: 20,
                              color: theme.colorScheme.onSurface,
                            ),
                          ),
                          Text(
                            '${e.reps}',
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: theme.colorScheme.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildActionButtons(BuildContext context, ThemeData theme) {
    return Row(
      children: [
        Expanded(
          child: SizedBox(
            height: 60,
            child: OutlinedButton(
              onPressed: () => Navigator.pop(context, 'goHome'),
              style: OutlinedButton.styleFrom(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(TrainingLayout.radiusMd),
                ),
                side: BorderSide(color: theme.colorScheme.outline),
                textStyle:
                    const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
              ),
              child: const Text('Back to Home'),
            ),
          ),
        ),
        const SizedBox(width: TrainingLayout.spacingSm),
        Expanded(
          child: SizedBox(
            height: 60,
            child: ElevatedButton(
              onPressed: () {
                Navigator.pushReplacement(
                  context,
                  platformPageRoute(
                    context: context,
                    builder: (context) => CircuitTrainingPage(
                      wearable: wearable,
                      sensorConfigProvider: sensorConfigProvider,
                      config: config,
                    ),
                  ),
                );
              },
              style: ElevatedButton.styleFrom(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(TrainingLayout.radiusMd),
                ),
                backgroundColor: theme.colorScheme.primary,
                foregroundColor: theme.colorScheme.onPrimary,
                textStyle:
                    const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              child: const Text('Start again'),
            ),
          ),
        ),
      ],
    );
  }

  Widget _summaryRow(ThemeData theme, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: TrainingLayout.spacingSm),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: theme.textTheme.titleMedium?.copyWith(
              fontSize: 18,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          Text(
            value,
            style: theme.textTheme.titleMedium?.copyWith(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: theme.colorScheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}
