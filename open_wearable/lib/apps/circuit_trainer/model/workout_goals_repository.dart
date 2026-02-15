// Circuit Trainer: Workout Goals Repository.
//
// Part of the Circuit Trainer module. This file contains domain models, detection logic, or persistence code.
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'package:open_wearable/apps/circuit_trainer/model/workout_record.dart';

const String _keyDailyGoals = 'workout_goals_daily';
const String _keyWeeklyGoals = 'workout_goals_weekly';
const String _keyMonthlyGoals = 'workout_goals_monthly';

/// Decodes a goal map from SharedPreferences.
Map<String, int> _loadGoalMap(SharedPreferences prefs, String key) {
  final json = prefs.getString(key);
  if (json == null) return {};
  try {
    final map = jsonDecode(json) as Map<String, dynamic>;
    return map.map(
      (k, v) => MapEntry(k, (v as num).toInt()),
    );
  } catch (_) {
    return {};
  }
}

/// Saves a goal map after removing invalid entries.
Future<void> _saveGoalMap(
    SharedPreferences prefs, String key, Map<String, int> goals) async {
  final filtered = Map.fromEntries(
    goals.entries.where((e) => e.key.isNotEmpty && e.value > 0),
  );
  await prefs.setString(key, jsonEncode(filtered));
}

/// Goals: exercise name -> target reps (e.g. "Push-ups": 50)
class WorkoutGoalsRepository {
  /// Loads daily goal targets.
  static Future<Map<String, int>> loadDailyGoals() async {
    final prefs = await SharedPreferences.getInstance();
    return _loadGoalMap(prefs, _keyDailyGoals);
  }

  /// Persists daily goal targets.
  static Future<void> saveDailyGoals(Map<String, int> goals) async {
    final prefs = await SharedPreferences.getInstance();
    await _saveGoalMap(prefs, _keyDailyGoals, goals);
  }

  /// Loads weekly goal targets.
  static Future<Map<String, int>> loadWeeklyGoals() async {
    final prefs = await SharedPreferences.getInstance();
    return _loadGoalMap(prefs, _keyWeeklyGoals);
  }

  /// Persists weekly goal targets.
  static Future<void> saveWeeklyGoals(Map<String, int> goals) async {
    final prefs = await SharedPreferences.getInstance();
    await _saveGoalMap(prefs, _keyWeeklyGoals, goals);
  }

  /// Loads monthly goal targets.
  static Future<Map<String, int>> loadMonthlyGoals() async {
    final prefs = await SharedPreferences.getInstance();
    return _loadGoalMap(prefs, _keyMonthlyGoals);
  }

  /// Persists monthly goal targets.
  static Future<void> saveMonthlyGoals(Map<String, int> goals) async {
    final prefs = await SharedPreferences.getInstance();
    await _saveGoalMap(prefs, _keyMonthlyGoals, goals);
  }

  /// Removes all goal targets across daily, weekly, and monthly scopes.
  static Future<void> clearAll() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyDailyGoals);
    await prefs.remove(_keyWeeklyGoals);
    await prefs.remove(_keyMonthlyGoals);
  }
}

/// Reps per exercise for today
Map<String, int> repsPerExerciseToday(List<WorkoutRecord> workouts) {
  final today = DateTime.now();
  return _repsForWorkoutsWhere(
    workouts,
    (w) =>
        w.timestamp.year == today.year &&
        w.timestamp.month == today.month &&
        w.timestamp.day == today.day,
  );
}

/// Reps per exercise for this week (Mon–Sun)
Map<String, int> repsPerExerciseThisWeek(List<WorkoutRecord> workouts) {
  final now = DateTime.now();
  final monday = now.subtract(Duration(days: now.weekday - 1));
  final mon = DateTime(monday.year, monday.month, monday.day);
  final sun = mon.add(const Duration(days: 6));
  return _repsForWorkoutsWhere(
    workouts,
    (w) {
      final d = DateTime(w.timestamp.year, w.timestamp.month, w.timestamp.day);
      return !d.isBefore(mon) && !d.isAfter(sun);
    },
  );
}

/// Reps per exercise for this month
Map<String, int> repsPerExerciseThisMonth(List<WorkoutRecord> workouts) {
  final now = DateTime.now();
  return _repsForWorkoutsWhere(
    workouts,
    (w) => w.timestamp.year == now.year && w.timestamp.month == now.month,
  );
}

/// Aggregates repetitions per exercise for workouts matching [predicate].
Map<String, int> _repsForWorkoutsWhere(
  List<WorkoutRecord> workouts,
  bool Function(WorkoutRecord) predicate,
) {
  final Map<String, int> sum = {};
  for (final w in workouts) {
    if (!predicate(w)) continue;
    for (final e in w.repsPerExercise.entries) {
      sum[e.key] = (sum[e.key] ?? 0) + e.value;
    }
  }
  return sum;
}
