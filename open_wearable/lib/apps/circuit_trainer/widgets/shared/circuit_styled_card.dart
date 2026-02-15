// Circuit Trainer: Circuit Styled Card.
//
// Part of the Circuit Trainer module. This file contains shared UI components used across Circuit Trainer screens.
import 'package:flutter/material.dart';

class CircuitStyledCard extends StatelessWidget {
  final Color color;
  final Border? border;
  final double radius;
  final double padding;
  final Widget child;

  const CircuitStyledCard({
    super.key,
    required this.color,
    required this.child,
    this.border,
    this.radius = 16,
    this.padding = 16,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(padding),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(radius),
        border: border,
      ),
      child: child,
    );
  }
}
