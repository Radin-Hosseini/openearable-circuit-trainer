// Circuit Trainer: Circuit Config Repository.
//
// Part of the Circuit Trainer module. This file contains domain models, detection logic, or persistence code.
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'package:open_wearable/apps/circuit_trainer/model/circuit_config.dart';

const String _keyCircuitConfig = 'circuit_config';

/// Repository for loading and saving [CircuitConfig] in SharedPreferences.
class CircuitConfigRepository {
  /// Loads the last saved config, or a default config if unavailable/invalid.
  static Future<CircuitConfig> loadConfig() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonStr = prefs.getString(_keyCircuitConfig);
    if (jsonStr == null) return const CircuitConfig();

    try {
      return CircuitConfig.fromJson(
        jsonDecode(jsonStr) as Map<String, dynamic>,
      );
    } catch (_) {
      return const CircuitConfig();
    }
  }

  /// Persists the provided workout configuration.
  static Future<void> saveConfig(CircuitConfig config) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyCircuitConfig, jsonEncode(config.toJson()));
  }
}
