// Circuit Trainer: Circuit Section Label.
//
// Part of the Circuit Trainer module. This file contains shared UI components used across Circuit Trainer screens.
import 'package:flutter/material.dart';

/// Section header with optional icon, used across circuit trainer screens.
class CircuitSectionLabel extends StatelessWidget {
  final String text;
  final IconData? icon;

  const CircuitSectionLabel({
    super.key,
    required this.text,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        if (icon != null) ...[
          Icon(icon!, size: 20, color: theme.colorScheme.primary),
          const SizedBox(width: 8),
        ],
        Text(
          text,
          style: theme.textTheme.titleMedium?.copyWith(
            color: theme.colorScheme.onSurface,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}
