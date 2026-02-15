// Circuit Trainer: Circuit Config Bottom Sheet.
//
// Part of the Circuit Trainer module. This file contains page-level UI and user flow widgets.
import 'package:flutter/material.dart';
import 'package:open_wearable/apps/circuit_trainer/model/circuit_config.dart';
import 'package:open_wearable/apps/circuit_trainer/model/circuit_config_repository.dart';
import 'package:open_wearable/apps/circuit_trainer/model/exercise_type.dart';
import 'package:open_wearable/apps/circuit_trainer/widgets/shared/circuit_number_stepper.dart';

class CircuitConfigBottomSheet extends StatefulWidget {
  final CircuitConfig initialConfig;
  final VoidCallback onSaved;

  const CircuitConfigBottomSheet({
    super.key,
    required this.initialConfig,
    required this.onSaved,
  });

  static Future<void> show(
    BuildContext context, {
    required CircuitConfig initialConfig,
    required VoidCallback onSaved,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.85,
        maxChildSize: 0.95,
        minChildSize: 0.5,
        expand: false,
        builder: (context, scrollController) => CircuitConfigBottomSheet(
          initialConfig: initialConfig,
          onSaved: onSaved,
        ),
      ),
    );
  }

  @override
  State<CircuitConfigBottomSheet> createState() =>
      _CircuitConfigBottomSheetState();
}

class _CircuitConfigBottomSheetState extends State<CircuitConfigBottomSheet> {
  late CircuitConfig _config;

  @override
  void initState() {
    super.initState();
    _config = widget.initialConfig;
  }

  void _save() {
    if (!_config.isValid) return;
    CircuitConfigRepository.saveConfig(_config);
    widget.onSaved();
    Navigator.of(context).pop();
  }

  Widget _buildCard(ThemeData theme, String label, Widget child) {
    return Card(
      elevation: 0,
      color: theme.colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
          width: 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: theme.colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 8),
            child,
          ],
        ),
      ),
    );
  }

  Widget _buildExerciseRow(ThemeData theme, CircuitExercise ex, int index) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              ex.type.displayName,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w500,
                color: ex.enabled
                    ? theme.colorScheme.onSurface
                    : theme.colorScheme.onSurface.withValues(alpha: 0.5),
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Switch(
            value: ex.enabled,
            onChanged: (v) {
              setState(() {
                final list = List<CircuitExercise>.from(_config.exercises);
                list[index] = ex.copyWith(enabled: v);
                _config = _config.copyWith(exercises: list);
              });
            },
          ),
          CircuitNumberStepper(
            value: ex.reps,
            min: 1,
            max: 99,
            compact: true,
            onChanged: (v) {
              final list = List<CircuitExercise>.from(_config.exercises);
              list[index] = ex.copyWith(reps: v);
              setState(() => _config = _config.copyWith(exercises: list));
            },
          ),
          IconButton(
            icon: const Icon(Icons.arrow_upward, size: 18),
            onPressed: index > 0 ? () => _moveExercise(index, -1) : null,
            style: IconButton.styleFrom(
              padding: const EdgeInsets.all(4),
              minimumSize: const Size(24, 24),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
          ),
          IconButton(
            icon: const Icon(Icons.arrow_downward, size: 18),
            onPressed: index < _config.exercises.length - 1
                ? () => _moveExercise(index, 1)
                : null,
            style: IconButton.styleFrom(
              padding: const EdgeInsets.all(4),
              minimumSize: const Size(24, 24),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
          ),
        ],
      ),
    );
  }

  void _moveExercise(int index, int delta) {
    final list = List<CircuitExercise>.from(_config.exercises);
    final newIndex = (index + delta).clamp(0, list.length - 1);
    if (newIndex == index) return;
    final item = list.removeAt(index);
    list.insert(newIndex, item);
    setState(() => _config = _config.copyWith(exercises: list));
  }

  Widget _buildRestRow(
    ThemeData theme,
    String label,
    int value,
    int min,
    int max,
    void Function(int) onChanged,
  ) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: theme.textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w500,
            color: theme.colorScheme.onSurface,
          ),
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircuitNumberStepper(
              value: value,
              min: min,
              max: max,
              compact: true,
              onChanged: (v) {
                setState(() => onChanged(v));
              },
            ),
            const SizedBox(width: 4),
            Text(
              's',
              style: theme.textTheme.bodyLarge?.copyWith(
                fontWeight: FontWeight.bold,
                color: theme.colorScheme.onSurface,
              ),
            ),
          ],
        ),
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
                    'Edit Workout',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  TextButton(
                    onPressed: _config.isValid ? _save : null,
                    child: const Text('Save'),
                  ),
                ],
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildCard(
                      theme,
                      'Sets / Rounds',
                      Center(
                        child: CircuitNumberStepper(
                          value: _config.sets,
                          min: 1,
                          max: 10,
                          onChanged: (v) => setState(
                              () => _config = _config.copyWith(sets: v)),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    _buildCard(
                      theme,
                      'Exercises',
                      Column(
                        children: List.generate(
                          _config.exercises.length,
                          (i) => _buildExerciseRow(
                            theme,
                            _config.exercises[i],
                            i,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    _buildCard(
                      theme,
                      'Rest',
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildRestRow(
                            theme,
                            'Between exercises',
                            _config.restBetweenExercisesSeconds,
                            5,
                            60,
                            (v) => setState(
                              () => _config = _config.copyWith(
                                restBetweenExercisesSeconds: v,
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          _buildRestRow(
                            theme,
                            'Between sets',
                            _config.restBetweenSetsSeconds,
                            30,
                            180,
                            (v) => setState(
                              () => _config = _config.copyWith(
                                restBetweenSetsSeconds: v,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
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
