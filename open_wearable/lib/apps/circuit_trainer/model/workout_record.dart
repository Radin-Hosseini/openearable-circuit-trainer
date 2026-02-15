// Circuit Trainer: Workout Record.
//
// Part of the Circuit Trainer module. This file contains domain models, detection logic, or persistence code.
/// Persisted representation of a completed workout session.
class WorkoutRecord {
  /// Timestamp when the workout was finished.
  final DateTime timestamp;

  /// Total workout duration in seconds.
  final int totalTimeSeconds;

  /// Total repetitions across all exercises.
  final int totalReps;

  /// Number of sets completed during this workout.
  final int setsCompleted;

  /// Total sets configured for this workout.
  final int totalSets;

  /// Repetition totals grouped by exercise display name.
  final Map<String, int> repsPerExercise;

  const WorkoutRecord({
    required this.timestamp,
    required this.totalTimeSeconds,
    required this.totalReps,
    required this.setsCompleted,
    required this.totalSets,
    required this.repsPerExercise,
  });

  /// Converts this record to JSON for local storage.
  Map<String, dynamic> toJson() => {
        'timestamp': timestamp.toIso8601String(),
        'totalTimeSeconds': totalTimeSeconds,
        'totalReps': totalReps,
        'setsCompleted': setsCompleted,
        'totalSets': totalSets,
        'repsPerExercise': repsPerExercise,
      };

  /// Builds a [WorkoutRecord] from persisted JSON.
  factory WorkoutRecord.fromJson(Map<String, dynamic> json) {
    final repsMap = json['repsPerExercise'] as Map<String, dynamic>? ?? {};
    return WorkoutRecord(
      timestamp: DateTime.parse(json['timestamp'] as String),
      totalTimeSeconds: json['totalTimeSeconds'] as int? ?? 0,
      totalReps: json['totalReps'] as int? ?? 0,
      setsCompleted: json['setsCompleted'] as int? ?? 0,
      totalSets: json['totalSets'] as int? ?? 0,
      repsPerExercise: repsMap.map((k, v) => MapEntry(k, v as int)),
    );
  }

  /// Returns [totalTimeSeconds] formatted as `mm:ss`.
  String get formattedDuration {
    final m = totalTimeSeconds ~/ 60;
    final s = totalTimeSeconds % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }
}
