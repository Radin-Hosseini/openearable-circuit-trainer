// AirPods Integration: Wearable Adapter.
//
// Part of the AirPods integration. This file adapts AirPods motion APIs to the
// app's Wearable and SensorManager interfaces.
import 'dart:async';

import 'package:flutter_airpods/flutter_airpods.dart';
import 'package:flutter_airpods/models/device_motion_data.dart';
import 'package:open_earable_flutter/open_earable_flutter.dart';
import 'package:open_wearable/models/airpods_sensors.dart';

/// Wearable adapter for AirPods Pro motion data.
class AirPodsWearable implements Wearable, SensorManager {
  static AirPodsWearable? _instance;

  final List<void Function()> _disconnectListeners = [];
  StreamSubscription<DeviceMotionData>? _connectionCheckSubscription;
  bool _isConnected = false;

  // Sensors are created lazily on first access.
  AirPodsUserAccelerationSensor? _userAccelSensor;
  AirPodsGravitySensor? _gravitySensor;
  AirPodsRotationRateSensor? _rotationRateSensor;
  AirPodsAttitudeSensor? _attitudeSensor;
  AirPodsHeadingSensor? _headingSensor;

  AirPodsWearable._internal();

  /// Returns the singleton instance.
  factory AirPodsWearable() {
    _instance ??= AirPodsWearable._internal();
    return _instance!;
  }

  @override
  String get name => "AirPods Pro";

  @override
  String get deviceId => "airpods-pro-motion";

  /// Indicates whether the initial motion handshake succeeded.
  bool get isConnected => _isConnected;

  /// All sensor streams exposed by this AirPods wearable.
  @override
  List<Sensor> get sensors {
    // Create sensors on first access
    _userAccelSensor ??= AirPodsUserAccelerationSensor();
    _gravitySensor ??= AirPodsGravitySensor();
    _rotationRateSensor ??= AirPodsRotationRateSensor();
    _attitudeSensor ??= AirPodsAttitudeSensor();
    _headingSensor ??= AirPodsHeadingSensor();

    return [
      _userAccelSensor!,
      _gravitySensor!,
      _rotationRateSensor!,
      _attitudeSensor!,
      _headingSensor!,
    ];
  }

  /// Tries to connect by waiting for at least one motion frame.
  Future<bool> connect() async {
    if (_isConnected) return true;

    // Start listening to check if AirPods are available
    final completer = Completer<bool>();
    Timer? timeout;

    _connectionCheckSubscription =
        FlutterAirpods.getAirPodsDeviceMotionUpdates.listen(
      (motionData) {
        // We received data, AirPods are connected
        if (!completer.isCompleted) {
          timeout?.cancel();
          _isConnected = true;
          _connectionCheckSubscription?.cancel();
          _connectionCheckSubscription = null;
          completer.complete(true);
        }
      },
      onError: (error) {
        if (!completer.isCompleted) {
          timeout?.cancel();
          completer.complete(false);
        }
      },
    );

    // Timeout after 3 seconds
    timeout = Timer(const Duration(seconds: 3), () {
      if (!completer.isCompleted) {
        _connectionCheckSubscription?.cancel();
        _connectionCheckSubscription = null;
        completer.complete(false);
      }
    });

    return completer.future;
  }

  /// Registers a callback invoked during [disconnect].
  @override
  void addDisconnectListener(void Function() listener) {
    _disconnectListeners.add(listener);
  }

  /// Stops active subscriptions and notifies registered disconnect listeners.
  @override
  Future<void> disconnect() async {
    _isConnected = false;
    _connectionCheckSubscription?.cancel();
    _connectionCheckSubscription = null;

    // Stop all sensors
    _userAccelSensor?.stop();
    _gravitySensor?.stop();
    _rotationRateSensor?.stop();
    _attitudeSensor?.stop();
    _headingSensor?.stop();

    // Notify listeners
    for (final listener in _disconnectListeners) {
      listener();
    }
    _disconnectListeners.clear();
  }

  /// Returns an optional icon path for UI representation.
  @override
  String? getWearableIconPath({bool darkmode = false}) {
    // Could add an AirPods icon here
    return null;
  }
}
