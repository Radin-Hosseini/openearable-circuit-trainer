// AirPods Integration: Sensors.
//
// Part of the AirPods integration. This file provides shared motion-stream
// management and concrete sensor implementations based on AirPods motion data.
import 'dart:async';

import 'package:flutter_airpods/flutter_airpods.dart';
import 'package:flutter_airpods/models/device_motion_data.dart';
import 'package:open_earable_flutter/open_earable_flutter.dart';

/// Shares a single AirPods motion stream across multiple sensor instances.
class AirPodsMotionDataManager {
  static AirPodsMotionDataManager? _instance;

  StreamSubscription<DeviceMotionData>? _subscription;
  final StreamController<DeviceMotionData> _broadcastController =
      StreamController<DeviceMotionData>.broadcast();

  int _listenerCount = 0;
  int _timestampOffset = 0;

  AirPodsMotionDataManager._internal();

  /// Returns the singleton instance.
  factory AirPodsMotionDataManager() {
    _instance ??= AirPodsMotionDataManager._internal();
    return _instance!;
  }

  /// Broadcast stream with raw AirPods motion updates.
  Stream<DeviceMotionData> get stream => _broadcastController.stream;

  /// Millisecond offset used to normalize sensor timestamps.
  int get timestampOffset => _timestampOffset;

  /// Registers a consumer and starts motion updates on first listener.
  void addListener() {
    _listenerCount++;
    if (_listenerCount == 1) {
      _start();
    }
  }

  /// Unregisters a consumer and stops updates when no listeners remain.
  void removeListener() {
    _listenerCount--;
    if (_listenerCount <= 0) {
      _listenerCount = 0;
      _stop();
    }
  }

  void _start() {
    if (_subscription != null) return;
    _timestampOffset = DateTime.now().millisecondsSinceEpoch;

    _subscription = FlutterAirpods.getAirPodsDeviceMotionUpdates.listen(
      _broadcastController.add,
      onError: (error) {
        // Handle error silently
      },
    );
  }

  void _stop() {
    _subscription?.cancel();
    _subscription = null;
  }

  /// Releases stream resources for application shutdown.
  void dispose() {
    _stop();
    _broadcastController.close();
  }
}

/// Base class for all AirPods-backed [Sensor] implementations.
abstract class AirPodsSensor implements Sensor {
  final StreamController<SensorValue> _streamController =
      StreamController<SensorValue>.broadcast();

  final AirPodsMotionDataManager _motionManager = AirPodsMotionDataManager();
  StreamSubscription<DeviceMotionData>? _subscription;
  bool _isActive = false;

  /// Lazily starts sensor collection when first accessed by the UI.
  @override
  Stream<SensorValue> get sensorStream {
    // Auto-start when someone listens
    if (!_isActive) {
      start();
    }
    return _streamController.stream;
  }

  @override
  int get timestampExponent => -3; // milliseconds

  @override
  List<SensorConfiguration> get relatedConfigurations => [];

  @override
  int get axisCount => axisNames.length;

  @override
  String get chartTitle => sensorName;

  @override
  String get shortChartTitle => sensorName;

  /// Starts forwarding values from the shared AirPods motion stream.
  void start() {
    if (_isActive) return;
    _isActive = true;
    _motionManager.addListener();

    _subscription = _motionManager.stream.listen(
      (motionData) {
        final timestamp = DateTime.now().millisecondsSinceEpoch -
            _motionManager.timestampOffset;
        final values = extractValues(motionData);
        _streamController.add(
          SensorDoubleValue(
            values: values,
            timestamp: timestamp,
          ),
        );
      },
    );
  }

  /// Stops forwarding values and unregisters from the shared stream.
  void stop() {
    if (!_isActive) return;
    _isActive = false;
    _subscription?.cancel();
    _subscription = null;
    _motionManager.removeListener();
  }

  /// Extracts the relevant values from one motion sample.
  List<double> extractValues(DeviceMotionData motionData);

  /// Closes this sensor stream permanently.
  void dispose() {
    stop();
    _streamController.close();
  }
}

/// User acceleration sensor (acceleration without gravity).
class AirPodsUserAccelerationSensor extends AirPodsSensor {
  @override
  String get sensorName => "User Acceleration";

  @override
  List<String> get axisNames => ["x", "y", "z"];

  @override
  List<String> get axisUnits => ["g", "g", "g"];

  @override
  List<double> extractValues(DeviceMotionData motionData) {
    return [
      motionData.userAcceleration.x.toDouble(),
      motionData.userAcceleration.y.toDouble(),
      motionData.userAcceleration.z.toDouble(),
    ];
  }
}

/// Gravity vector sensor.
class AirPodsGravitySensor extends AirPodsSensor {
  @override
  String get sensorName => "Gravity";

  @override
  List<String> get axisNames => ["x", "y", "z"];

  @override
  List<String> get axisUnits => ["g", "g", "g"];

  @override
  List<double> extractValues(DeviceMotionData motionData) {
    return [
      motionData.gravity.x.toDouble(),
      motionData.gravity.y.toDouble(),
      motionData.gravity.z.toDouble(),
    ];
  }
}

/// Rotation-rate sensor (gyroscope).
class AirPodsRotationRateSensor extends AirPodsSensor {
  @override
  String get sensorName => "Rotation Rate";

  @override
  List<String> get axisNames => ["x", "y", "z"];

  @override
  List<String> get axisUnits => ["rad/s", "rad/s", "rad/s"];

  @override
  List<double> extractValues(DeviceMotionData motionData) {
    return [
      motionData.rotationRate.x.toDouble(),
      motionData.rotationRate.y.toDouble(),
      motionData.rotationRate.z.toDouble(),
    ];
  }
}

/// Attitude sensor (roll, pitch, yaw Euler angles).
class AirPodsAttitudeSensor extends AirPodsSensor {
  @override
  String get sensorName => "Attitude";

  @override
  List<String> get axisNames => ["roll", "pitch", "yaw"];

  @override
  List<String> get axisUnits => ["rad", "rad", "rad"];

  @override
  List<double> extractValues(DeviceMotionData motionData) {
    return [
      motionData.attitude.roll.toDouble(),
      motionData.attitude.pitch.toDouble(),
      motionData.attitude.yaw.toDouble(),
    ];
  }
}

/// Heading sensor.
class AirPodsHeadingSensor extends AirPodsSensor {
  @override
  String get sensorName => "Heading";

  @override
  List<String> get axisNames => ["heading"];

  @override
  List<String> get axisUnits => ["°"];

  @override
  List<double> extractValues(DeviceMotionData motionData) {
    return [motionData.heading.toDouble()];
  }
}
