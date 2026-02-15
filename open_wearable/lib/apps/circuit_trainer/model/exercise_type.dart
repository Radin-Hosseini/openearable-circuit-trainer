// Circuit Trainer: Exercise Type.
//
// Part of the Circuit Trainer module. This file contains domain models, detection logic, or persistence code.
/// Supported exercise types in the circuit training flow.
enum ExerciseType {
  /// Push-up repetitions detected from motion data.
  pushUp,

  /// Squat repetitions detected from motion data.
  squat,

  /// Jump-rope jumps detected from motion data.
  jumpRope,
}

/// Presentation helpers for [ExerciseType].
extension ExerciseTypeExtension on ExerciseType {
  /// Human-readable name shown in the UI.
  String get displayName {
    switch (this) {
      case ExerciseType.pushUp:
        return 'Push-ups';
      case ExerciseType.squat:
        return 'Squats';
      case ExerciseType.jumpRope:
        return 'Jump Rope';
    }
  }
}
