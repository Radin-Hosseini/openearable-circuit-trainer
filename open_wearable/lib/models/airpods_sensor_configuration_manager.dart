// AirPods Integration: Sensor Configuration Manager.
//
// Part of the AirPods integration. This file provides a no-op configuration
// manager because AirPods motion sensors are not configurable in this app.
import 'dart:async';

import 'package:open_earable_flutter/open_earable_flutter.dart';

/// No-op [SensorConfigurationManager] for AirPods.
class AirPodsSensorConfigurationManager implements SensorConfigurationManager {
  /// AirPods expose no configurable sensor parameters here.
  @override
  List<SensorConfiguration> get sensorConfigurations => [];

  final _sensorConfigurationStreamController = StreamController<
      Map<SensorConfiguration, SensorConfigurationValue>>.broadcast();

  /// Stream of configuration changes (always empty for AirPods).
  @override
  Stream<Map<SensorConfiguration, SensorConfigurationValue>>
      get sensorConfigurationStream =>
          _sensorConfigurationStreamController.stream;

  /// Closes internal stream resources.
  void dispose() {
    _sensorConfigurationStreamController.close();
  }
}
