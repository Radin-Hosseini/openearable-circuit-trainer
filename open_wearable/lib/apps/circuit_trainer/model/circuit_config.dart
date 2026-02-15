// Circuit Trainer: Circuit Config.
//
// Part of the Circuit Trainer module. This file contains domain models, detection logic, or persistence code.
import 'package:open_wearable/apps/circuit_trainer/model/exercise_type.dart';

/// One exercise entry in a configured circuit.
class CircuitExercise {
  /// Type of exercise to perform.
  final ExerciseType type;

  /// Target repetitions for this exercise.
  final int reps;

  /// Whether this exercise is active in the workout.
  final bool enabled;

  const CircuitExercise({
    required this.type,
    required this.reps,
    this.enabled = true,
  });

  /// Returns a modified copy of this exercise.
  CircuitExercise copyWith({
    ExerciseType? type,
    int? reps,
    bool? enabled,
  }) {
    return CircuitExercise(
      type: type ?? this.type,
      reps: reps ?? this.reps,
      enabled: enabled ?? this.enabled,
    );
  }

  /// Converts this exercise to JSON for local storage.
  Map<String, dynamic> toJson() => {
        'type': type.name,
        'reps': reps,
        'enabled': enabled,
      };

  /// Builds a [CircuitExercise] from persisted JSON.
  factory CircuitExercise.fromJson(Map<String, dynamic> json) {
    return CircuitExercise(
      type: ExerciseType.values.firstWhere(
        (e) => e.name == json['type'],
        orElse: () => ExerciseType.pushUp,
      ),
      reps: json['reps'] as int? ?? 5,
      enabled: json['enabled'] as bool? ?? true,
    );
  }
}

/// Full workout configuration for circuit training.
class CircuitConfig {
  /// Number of sets (rounds) to complete.
  final int sets;

  /// Ordered exercise list for each set.
  final List<CircuitExercise> exercises;

  /// Rest duration between exercises in seconds.
  final int restBetweenExercisesSeconds;

  /// Rest duration between sets in seconds.
  final int restBetweenSetsSeconds;

  const CircuitConfig({
    this.sets = 3,
    this.exercises = const [
      CircuitExercise(type: ExerciseType.pushUp, reps: 5),
      CircuitExercise(type: ExerciseType.squat, reps: 5),
      CircuitExercise(type: ExerciseType.jumpRope, reps: 5),
    ],
    this.restBetweenExercisesSeconds = 5,
    this.restBetweenSetsSeconds = 60,
  });

  /// Exercises that are currently enabled.
  List<CircuitExercise> get enabledExercises =>
      exercises.where((e) => e.enabled).toList();

  /// Returns a modified copy of this config.
  CircuitConfig copyWith({
    int? sets,
    List<CircuitExercise>? exercises,
    int? restBetweenExercisesSeconds,
    int? restBetweenSetsSeconds,
  }) {
    return CircuitConfig(
      sets: sets ?? this.sets,
      exercises: exercises ?? this.exercises,
      restBetweenExercisesSeconds:
          restBetweenExercisesSeconds ?? this.restBetweenExercisesSeconds,
      restBetweenSetsSeconds:
          restBetweenSetsSeconds ?? this.restBetweenSetsSeconds,
    );
  }

  /// Whether this config passes all validation rules for starting a workout.
  bool get isValid =>
      sets >= 1 &&
      sets <= 10 &&
      enabledExercises.isNotEmpty &&
      enabledExercises.every((e) => e.reps > 0) &&
      restBetweenExercisesSeconds >= 5 &&
      restBetweenExercisesSeconds <= 60 &&
      restBetweenSetsSeconds >= 30 &&
      restBetweenSetsSeconds <= 180;

  /// Converts this configuration to JSON for local storage.
  Map<String, dynamic> toJson() => {
        'sets': sets,
        'exercises': exercises.map((e) => e.toJson()).toList(),
        'restBetweenExercisesSeconds': restBetweenExercisesSeconds,
        'restBetweenSetsSeconds': restBetweenSetsSeconds,
      };

  /// Builds a [CircuitConfig] from persisted JSON.
  factory CircuitConfig.fromJson(Map<String, dynamic> json) {
    final exercisesList = json['exercises'] as List<dynamic>? ?? [];
    return CircuitConfig(
      sets: json['sets'] as int? ?? 3,
      exercises: exercisesList
          .map((e) => CircuitExercise.fromJson(e as Map<String, dynamic>))
          .toList(),
      restBetweenExercisesSeconds:
          json['restBetweenExercisesSeconds'] as int? ?? 5,
      restBetweenSetsSeconds: json['restBetweenSetsSeconds'] as int? ?? 60,
    );
  }
}
