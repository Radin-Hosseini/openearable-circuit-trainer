// Circuit Trainer: Workout History Repository.
//
// Part of the Circuit Trainer module. This file contains domain models, detection logic, or persistence code.
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'package:open_wearable/apps/circuit_trainer/model/workout_record.dart';

const String _keyWorkoutHistory = 'workout_history';
const String _keyPersonalBest = 'workout_personal_best';

/// Persistence layer for workout history and personal-best statistics.
class WorkoutHistoryRepository {
  /// Loads the saved personal best (highest total reps in a single workout).
  static Future<int> getPersonalBest() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_keyPersonalBest) ?? 0;
  }

  /// Returns true if this workout is a new personal best.
  static Future<bool> saveWorkoutAndCheckPB(WorkoutRecord record) async {
    final current = await getPersonalBest();
    final isNewPB = record.totalReps > current;
    await saveWorkout(record);
    if (isNewPB) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_keyPersonalBest, record.totalReps);
    }
    return isNewPB;
  }

  /// Consecutive days with at least one workout, counting backwards from most recent.
  static int computeStreak(List<WorkoutRecord> workouts) {
    if (workouts.isEmpty) return 0;
    final dateSet = workouts
        .map((w) =>
            DateTime(w.timestamp.year, w.timestamp.month, w.timestamp.day))
        .toSet();
    final dates = dateSet.toList()..sort((a, b) => b.compareTo(a));
    if (dates.isEmpty) return 0;

    var streak = 0;
    var expect = dates.first;
    for (final d in dates) {
      if (DateTime(d.year, d.month, d.day) == expect) {
        streak++;
        expect = expect.subtract(const Duration(days: 1));
      } else {
        break;
      }
    }
    return streak;
  }

  /// Loads all saved workouts, newest first.
  ///
  /// Invalid or corrupted entries are skipped.
  static Future<List<WorkoutRecord>> loadWorkouts() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonList = prefs.getStringList(_keyWorkoutHistory);
    if (jsonList == null) return [];

    return jsonList
        .map((s) {
          try {
            return WorkoutRecord.fromJson(
              jsonDecode(s) as Map<String, dynamic>,
            );
          } catch (_) {
            return null;
          }
        })
        .whereType<WorkoutRecord>()
        .toList();
  }

  /// Saves a new workout and keeps only the most recent 100 entries.
  static Future<void> saveWorkout(WorkoutRecord record) async {
    final workouts = await loadWorkouts();
    workouts.insert(0, record);
    const maxWorkouts = 100;
    final toSave = workouts.take(maxWorkouts).toList();

    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      _keyWorkoutHistory,
      toSave.map((w) => jsonEncode(w.toJson())).toList(),
    );
  }

  /// Clears all stored workouts and personal-best data.
  static Future<void> clearAll() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyWorkoutHistory);
    await prefs.remove(_keyPersonalBest);
  }
}
