// AirPods Integration: Posture Attitude Tracker.
//
// Part of the AirPods integration. This tracker converts AirPods motion
// attitude into posture-tracker orientation updates.
import 'dart:async';
import 'dart:math';

import 'package:flutter_airpods/flutter_airpods.dart';
import 'package:flutter_airpods/models/device_motion_data.dart';
import 'package:open_wearable/apps/posture_tracker/model/attitude.dart';
import 'package:open_wearable/apps/posture_tracker/model/attitude_tracker.dart';
import 'package:open_wearable/apps/posture_tracker/model/ewma.dart';

/// Attitude tracker implementation backed by AirPods motion updates.
class AirPodsAttitudeTracker extends AttitudeTracker {
  StreamSubscription<DeviceMotionData>? _subscription;

  /// AirPods availability is resolved when the stream subscription starts.
  @override
  bool get isAvailable {
    return true;
  }

  @override
  bool get isTracking => _subscription != null && !_subscription!.isPaused;

  final EWMA _rollEWMA = EWMA(0.5);
  final EWMA _pitchEWMA = EWMA(0.5);
  final EWMA _yawEWMA = EWMA(0.5);

  /// Creates a tracker with EWMA smoothing for roll, pitch, and yaw.
  AirPodsAttitudeTracker();

  /// Starts or resumes tracking from AirPods motion data.
  @override
  void start() {
    if (_subscription?.isPaused ?? false) {
      _subscription?.resume();
      return;
    }

    // Try to start listening to AirPods motion data
    // If AirPods are not available, the stream will simply not emit data
    setAvailability(true);

    // Calibrate to initial attitude (will be set when first data arrives)
    calibrate(Attitude(roll: 0.0, pitch: 0.0, yaw: 0.0));

    _subscription = FlutterAirpods.getAirPodsDeviceMotionUpdates.listen(
      (motionData) {
        // Convert quaternion to roll, pitch, yaw
        final quaternion = motionData.attitude.quaternion;
        final angles = _quaternionToEuler(
          quaternion.x.toDouble(),
          quaternion.y.toDouble(),
          quaternion.z.toDouble(),
          quaternion.w.toDouble(),
        );

        // AirPods orientation is different from OpenEarable
        // The coordinate system is rotated, so we need to swap roll and pitch
        // and adjust signs to match the OpenEarable coordinate system
        // Note: The view already negates pitch, so we need to account for that
        double roll = _rollEWMA
            .update(-angles[1]); // Use pitch as roll (side tilt), negated
        double pitch = _pitchEWMA.update(
          -angles[0],
        ); // Use roll as pitch (forward/backward), negated (view will negate again, so this fixes the direction)
        double yaw = _yawEWMA.update(angles[2]);

        updateAttitude(roll: roll, pitch: pitch, yaw: yaw);
      },
      onError: (error) {
        // AirPods not available or error occurred
        setAvailability(false);
      },
    );
  }

  /// Converts a quaternion to Euler angles: `[roll, pitch, yaw]`.
  List<double> _quaternionToEuler(double x, double y, double z, double w) {
    // Roll (rotation around X-axis)
    final sinrCosp = 2 * (w * x + y * z);
    final cosrCosp = 1 - 2 * (x * x + y * y);
    final roll = atan2(sinrCosp, cosrCosp);

    // Pitch (rotation around Y-axis)
    final sinp = 2 * (w * y - z * x);
    double pitch;
    if (sinp.abs() >= 1) {
      pitch = (sinp >= 0 ? 1 : -1) * pi / 2; // Use 90 degrees if out of range
    } else {
      pitch = asin(sinp);
    }

    // Yaw (rotation around Z-axis)
    final sinyCosp = 2 * (w * z + x * y);
    final cosyCosp = 1 - 2 * (y * y + z * z);
    final yaw = atan2(sinyCosp, cosyCosp);

    return [roll, pitch, yaw];
  }

  /// Pauses tracking without releasing the stream subscription.
  @override
  void stop() {
    _subscription?.pause();
  }

  /// Fully stops tracking and releases stream resources.
  @override
  void cancel() {
    stop();
    _subscription?.cancel();
    super.cancel();
  }
}
