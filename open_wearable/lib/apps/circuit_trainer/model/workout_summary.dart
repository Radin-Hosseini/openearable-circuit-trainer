// Circuit Trainer: Workout Summary.
//
// Part of the Circuit Trainer module. This file contains domain models, detection logic, or persistence code.
import 'package:open_wearable/apps/circuit_trainer/model/exercise_type.dart';

/// Repetition result for a single exercise type.
class ExerciseReps {
  /// Exercise category.
  final ExerciseType type;

  /// Number of counted repetitions.
  final int reps;

  const ExerciseReps({required this.type, required this.reps});
}

/// Aggregated summary shown after a completed workout.
class WorkoutSummary {
  /// Total elapsed workout time.
  final Duration totalTime;

  /// Total repetitions across all exercises.
  final int totalReps;

  /// Number of sets completed by the user.
  final int setsCompleted;

  /// Total number of sets planned in config.
  final int totalSets;

  /// Repetition totals for each exercise type.
  final List<ExerciseReps> repsPerExercise;

  const WorkoutSummary({
    required this.totalTime,
    required this.totalReps,
    required this.setsCompleted,
    required this.totalSets,
    required this.repsPerExercise,
  });
}
