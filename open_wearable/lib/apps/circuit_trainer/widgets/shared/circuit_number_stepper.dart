// Circuit Trainer: Circuit Number Stepper.
//
// Part of the Circuit Trainer module. This file contains shared UI components used across Circuit Trainer screens.
import 'package:flutter/material.dart';

/// +/- number stepper used in circuit config and goals.
class CircuitNumberStepper extends StatelessWidget {
  final int value;
  final int min;
  final int max;
  final bool compact;
  final ValueChanged<int> onChanged;

  const CircuitNumberStepper({
    super.key,
    required this.value,
    required this.min,
    required this.max,
    this.compact = false,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final size = compact ? 36.0 : 48.0;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Material(
          color: theme.colorScheme.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            onTap: value > min ? () => onChanged(value - 1) : null,
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              width: size,
              height: size,
              child: Icon(
                Icons.remove,
                size: compact ? 20 : 24,
                color: value > min
                    ? theme.colorScheme.primary
                    : theme.disabledColor,
              ),
            ),
          ),
        ),
        SizedBox(
          width: compact ? 44 : 56,
          child: Text(
            '$value',
            textAlign: TextAlign.center,
            style: (compact
                    ? theme.textTheme.titleMedium
                    : theme.textTheme.headlineSmall)
                ?.copyWith(
              fontWeight: FontWeight.bold,
              fontFeatures: const [FontFeature.tabularFigures()],
              color: theme.colorScheme.onSurface,
            ),
          ),
        ),
        Material(
          color: theme.colorScheme.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            onTap: value < max ? () => onChanged(value + 1) : null,
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              width: size,
              height: size,
              child: Icon(
                Icons.add,
                size: compact ? 20 : 24,
                color: value < max
                    ? theme.colorScheme.primary
                    : theme.disabledColor,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
