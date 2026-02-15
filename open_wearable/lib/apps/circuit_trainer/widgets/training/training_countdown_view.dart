// Circuit Trainer: Training Countdown View.
//
// Part of the Circuit Trainer module. This file contains training-phase UI components.
import 'package:flutter/material.dart';

class TrainingCountdownView extends StatelessWidget {
  final int countdownValue;

  const TrainingCountdownView({
    super.key,
    required this.countdownValue,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final text = countdownValue == 0 ? 'Go!' : '$countdownValue';

    return Scaffold(
      backgroundColor: theme.colorScheme.surfaceContainerLowest,
      body: SizedBox.expand(
        child: Center(
          child: Text(
            text,
            style: theme.textTheme.displayLarge?.copyWith(
              fontSize: 220,
              fontWeight: FontWeight.bold,
              fontFeatures: const [FontFeature.tabularFigures()],
              color: theme.colorScheme.primary,
              height: 1.0,
            ),
          ),
        ),
      ),
    );
  }
}
