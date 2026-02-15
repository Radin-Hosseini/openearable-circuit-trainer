// Circuit Trainer: Training Rest Timer Ring.
//
// Part of the Circuit Trainer module. This file contains training-phase UI components.
import 'package:flutter/material.dart';

import 'package:open_wearable/apps/circuit_trainer/widgets/shared/training_layout.dart';

class TrainingRestTimerRing extends StatelessWidget {
  final int restSecondsLeft;
  final int restTotalSeconds;
  final String nextExerciseName;
  final Color accentColor;

  const TrainingRestTimerRing({
    super.key,
    required this.restSecondsLeft,
    required this.restTotalSeconds,
    required this.nextExerciseName,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final progress =
        restTotalSeconds > 0 ? 1.0 - (restSecondsLeft / restTotalSeconds) : 1.0;
    const double size = 180;

    return Column(
      children: [
        SizedBox(
          width: size,
          height: size,
          child: Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                width: size,
                height: size,
                child: CircularProgressIndicator(
                  value: progress,
                  strokeWidth: 12,
                  backgroundColor: accentColor.withValues(alpha: 0.2),
                  valueColor: AlwaysStoppedAnimation<Color>(accentColor),
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '$restSecondsLeft',
                    style: theme.textTheme.displayMedium?.copyWith(
                      fontSize: 56,
                      fontWeight: FontWeight.bold,
                      fontFeatures: const [FontFeature.tabularFigures()],
                      color: accentColor,
                      height: 1.1,
                    ),
                  ),
                  Text(
                    'seconds',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontSize: 16,
                      color: accentColor.withValues(alpha: 0.9),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Next: $nextExerciseName',
          style: theme.textTheme.titleLarge?.copyWith(
            fontSize: TrainingLayout.exerciseNameFontSize,
            fontWeight: FontWeight.w600,
            color: theme.colorScheme.onSurface,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}
