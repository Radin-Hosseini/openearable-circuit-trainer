// Circuit Trainer: Exercise Detector.
//
// Part of the Circuit Trainer module. This file contains domain models, detection logic, or persistence code.
import 'dart:collection';
import 'dart:math' show sqrt, acos, pi;

import 'package:flutter_airpods/models/device_motion_data.dart';

/// Common contract for exercise-specific repetition detectors.
abstract class ExerciseDetector {
  /// Resets internal detector state before a new exercise begins.
  void reset();

  /// Processes one motion frame and returns `true` when a rep is detected.
  bool process(DeviceMotionData motionData, DateTime now);

  /// Sets the phase start time to ignore the unstable first samples.
  void setTrackingStartTime(DateTime? time);
}

/// Detector tuned for push-up cycles (down then up motion).
class PushUpDetector implements ExerciseDetector {
  List<double>? _g0;
  static const double _maxAngleDeg = 50.0;
  static const double _countMaxAngleDeg = 38.0;
  bool _isPushupPhase = false;
  DateTime? _pushupPhaseStartTime;
  DateTime? _downCandidateSince;
  static const int _minDownDetectMs = 90;
  static const double _downThreshold = -0.22;
  static const double _upThreshold = 0.1;
  DateTime? _lastCountTime;
  static const int _cooldownMs = 220;
  static const int _cycleMinMs = 320;
  static const int _cycleMaxMs = 5000;
  final List<double> _vRecent = [];
  static const int _smoothCount = 3;
  DateTime? _trackingStartTime;

  @override
  void setTrackingStartTime(DateTime? time) => _trackingStartTime = time;

  @override
  void reset() {
    _g0 = null;
    _isPushupPhase = false;
    _pushupPhaseStartTime = null;
    _downCandidateSince = null;
    _lastCountTime = null;
    _vRecent.clear();
  }

  @override
  bool process(DeviceMotionData motionData, DateTime now) {
    if (_trackingStartTime != null &&
        now.difference(_trackingStartTime!).inMilliseconds < 500) {
      return false;
    }

    final gx = motionData.gravity.x.toDouble();
    final gy = motionData.gravity.y.toDouble();
    final gz = motionData.gravity.z.toDouble();
    final gNorm = sqrt((gx * gx + gy * gy + gz * gz).clamp(0.01, 4.0));
    final g = [gx / gNorm, gy / gNorm, gz / gNorm];

    if (_g0 == null) {
      if (_trackingStartTime != null &&
          now.difference(_trackingStartTime!).inMilliseconds > 1000) {
        _g0 = List<double>.from(g);
      }
      return false;
    }

    final dot =
        (g[0] * _g0![0] + g[1] * _g0![1] + g[2] * _g0![2]).clamp(-1.0, 1.0);
    final angleDeg = acos(dot) * 180.0 / pi;
    if (angleDeg > _maxAngleDeg) {
      _isPushupPhase = false;
      _pushupPhaseStartTime = null;
      _downCandidateSince = null;
      _vRecent.clear();
      return false;
    }

    final ux = motionData.userAcceleration.x.toDouble();
    final uy = motionData.userAcceleration.y.toDouble();
    final uz = motionData.userAcceleration.z.toDouble();
    final v = -(ux * gx + uy * gy + uz * gz) / gNorm;

    _vRecent.add(v);
    if (_vRecent.length > _smoothCount) _vRecent.removeAt(0);
    final smoothed = _vRecent.isEmpty
        ? v
        : _vRecent.reduce((a, b) => a + b) / _vRecent.length;

    if (smoothed < _downThreshold && !_isPushupPhase) {
      _downCandidateSince ??= now;
      if (now.difference(_downCandidateSince!).inMilliseconds >=
          _minDownDetectMs) {
        _isPushupPhase = true;
        _pushupPhaseStartTime = now;
        _downCandidateSince = null;
      }
    } else {
      _downCandidateSince = null;
    }

    if (smoothed > _upThreshold &&
        angleDeg <= _countMaxAngleDeg &&
        _isPushupPhase &&
        _pushupPhaseStartTime != null) {
      final cycleMs = now.difference(_pushupPhaseStartTime!).inMilliseconds;
      final durationOk = cycleMs >= _cycleMinMs && cycleMs <= _cycleMaxMs;
      final cooldownOk = _lastCountTime == null ||
          now.difference(_lastCountTime!).inMilliseconds >= _cooldownMs;

      if (durationOk && cooldownOk) {
        _lastCountTime = now;
        _isPushupPhase = false;
        _pushupPhaseStartTime = null;
        return true;
      }
      _isPushupPhase = false;
      _pushupPhaseStartTime = null;
    }
    return false;
  }
}

/// Detector tuned for squat cycles using filtered vertical acceleration.
class SquatDetector implements ExerciseDetector {
  double _filteredAccel = 0.0;
  static const double _lowpassAlpha = 0.25;
  final Queue<double> _accelHistory = Queue<double>();
  static const int _varianceWindowSize = 12;
  String _squatState = 'idle';
  double _minAccelSeen = 0.0;
  double _maxAccelSeen = 0.0;
  int _framesInCurrentState = 0;
  double _prevFilteredAccel = 0.0;
  int _framesSinceDescendStart = 0;
  double _descentIntegral = 0.0;
  double _lastDtSeconds = 0.02;
  DateTime? _lastMotionTimestamp;
  int _deepFrames = 0;
  int _calibrationFrames = 0;
  static const int _calibrationRequired = 20;
  static const double _descendThreshold = -0.14;
  static const double _ascendThreshold = 0.10;
  static const double _minPeakStrength = 0.18;
  static const int _minFramesInPhase = 3;
  static const int _minCycleFrames = 14;
  static const double _minDescentIntegral = 0.12;
  static const double _deepDescendThreshold = -0.20;
  static const int _minDeepFrames = 4;
  DateTime? _trackingStartTime;

  @override
  void setTrackingStartTime(DateTime? time) => _trackingStartTime = time;

  @override
  void reset() {
    _accelHistory.clear();
    _filteredAccel = 0.0;
    _prevFilteredAccel = 0.0;
    _squatState = 'idle';
    _minAccelSeen = 0.0;
    _maxAccelSeen = 0.0;
    _framesInCurrentState = 0;
    _calibrationFrames = 0;
    _descentIntegral = 0.0;
    _lastMotionTimestamp = null;
    _framesSinceDescendStart = 0;
    _deepFrames = 0;
  }

  @override
  bool process(DeviceMotionData motionData, DateTime now) {
    if (_trackingStartTime != null &&
        now.difference(_trackingStartTime!).inMilliseconds < 500) {
      return false;
    }

    if (_lastMotionTimestamp != null) {
      final dt = now.difference(_lastMotionTimestamp!).inMicroseconds / 1e6;
      _lastDtSeconds = dt.clamp(0.005, 0.05);
    }
    _lastMotionTimestamp = now;

    final userAccel = motionData.userAcceleration;
    final gravity = motionData.gravity;
    final rawVerticalAccel = -(userAccel.x * gravity.x +
            userAccel.y * gravity.y +
            userAccel.z * gravity.z)
        .toDouble();

    _filteredAccel =
        _lowpassAlpha * rawVerticalAccel + (1 - _lowpassAlpha) * _filteredAccel;
    _accelHistory.addLast(_filteredAccel);
    if (_accelHistory.length > _varianceWindowSize) _accelHistory.removeFirst();

    return _detectSquat();
  }

  bool _detectSquat() {
    if (_calibrationFrames < _calibrationRequired) {
      _calibrationFrames++;
      _prevFilteredAccel = _filteredAccel;
      return false;
    }
    _framesInCurrentState++;

    switch (_squatState) {
      case 'idle':
        if (_filteredAccel < _descendThreshold) {
          _squatState = 'down';
          _minAccelSeen = _filteredAccel;
          _maxAccelSeen = 0.0;
          _framesInCurrentState = 0;
          _framesSinceDescendStart = 0;
          _descentIntegral = 0.0;
          _deepFrames = 0;
        }
        break;
      case 'down':
        _framesSinceDescendStart++;
        if (_filteredAccel < _minAccelSeen) _minAccelSeen = _filteredAccel;
        if (_filteredAccel < 0)
          _descentIntegral += (-_filteredAccel) * _lastDtSeconds;
        if (_filteredAccel < _deepDescendThreshold) _deepFrames++;
        if (_filteredAccel > _ascendThreshold &&
            _framesInCurrentState >= _minFramesInPhase) {
          _squatState = 'up';
          _maxAccelSeen = _filteredAccel;
          _framesInCurrentState = 0;
        }
        break;
      case 'up':
        _framesSinceDescendStart++;
        if (_filteredAccel > _maxAccelSeen) _maxAccelSeen = _filteredAccel;

        final peakPassed = _filteredAccel < _prevFilteredAccel &&
            _filteredAccel < _maxAccelSeen * 0.5;
        final nextSquatStarting = _filteredAccel < _descendThreshold;
        final validSquat = _minAccelSeen.abs() >= _minPeakStrength &&
            _maxAccelSeen >= _minPeakStrength &&
            _framesSinceDescendStart >= _minCycleFrames &&
            _descentIntegral >= _minDescentIntegral &&
            _deepFrames >= _minDeepFrames;

        if (_framesInCurrentState >= _minFramesInPhase) {
          if (nextSquatStarting) {
            if (validSquat) {
              _squatState = 'down';
              _minAccelSeen = _filteredAccel;
              _maxAccelSeen = 0.0;
              _framesInCurrentState = 0;
              _framesSinceDescendStart = 0;
              _descentIntegral = 0.0;
              _deepFrames = 0;
              _prevFilteredAccel = _filteredAccel;
              return true;
            } else {
              _squatState = 'down';
              _minAccelSeen = _filteredAccel;
              _maxAccelSeen = 0.0;
              _framesInCurrentState = 0;
              _framesSinceDescendStart = 0;
              _descentIntegral = 0.0;
              _deepFrames = 0;
            }
          } else if (peakPassed) {
            if (validSquat) {
              _squatState = 'idle';
              _minAccelSeen = 0.0;
              _maxAccelSeen = 0.0;
              _framesInCurrentState = 0;
              _framesSinceDescendStart = 0;
              _descentIntegral = 0.0;
              _deepFrames = 0;
              _prevFilteredAccel = _filteredAccel;
              return true;
            } else {
              _squatState = 'idle';
              _minAccelSeen = 0.0;
              _maxAccelSeen = 0.0;
              _framesInCurrentState = 0;
              _framesSinceDescendStart = 0;
              _descentIntegral = 0.0;
              _deepFrames = 0;
            }
          }
        }
        break;
    }
    _prevFilteredAccel = _filteredAccel;
    return false;
  }
}

/// Detector tuned for rhythmic jump-rope motion.
class JumpRopeDetector implements ExerciseDetector {
  final Queue<double> _accelHistory = Queue<double>();
  static const int _historySize = 10;
  bool _isInJump = false;
  double _peakAccel = 0.0;
  DateTime? _lastJumpTime;
  double _dynamicThreshold = 0.35;
  final double _minThreshold = 0.08;
  final double _maxThreshold = 0.5;
  static const int _minJumpIntervalMs = 150;
  final Queue<double> _jumpPeaks = Queue<double>();
  static const int _peakHistorySize = 5;
  DateTime? _trackingStartTime;

  @override
  void setTrackingStartTime(DateTime? time) => _trackingStartTime = time;

  @override
  void reset() {
    _accelHistory.clear();
    _jumpPeaks.clear();
    _isInJump = false;
    _peakAccel = 0.0;
    _lastJumpTime = null;
    _dynamicThreshold = 0.15;
  }

  @override
  bool process(DeviceMotionData motionData, DateTime now) {
    if (_trackingStartTime != null &&
        now.difference(_trackingStartTime!).inMilliseconds < 500) {
      return false;
    }

    final userAccel = motionData.userAcceleration;
    final gravity = motionData.gravity;
    final verticalAccel = -(userAccel.x * gravity.x +
            userAccel.y * gravity.y +
            userAccel.z * gravity.z)
        .toDouble();

    _accelHistory.addLast(verticalAccel);
    if (_accelHistory.length > _historySize) _accelHistory.removeFirst();
    final smoothedAccel = _accelHistory.isEmpty
        ? 0.0
        : _accelHistory.reduce((a, b) => a + b) / _accelHistory.length;

    return _detectJump(smoothedAccel, now);
  }

  bool _detectJump(double accel, DateTime now) {
    if (!_isInJump) {
      if (accel > _dynamicThreshold) {
        _isInJump = true;
        _peakAccel = accel;
      }
    } else {
      if (accel > _peakAccel) _peakAccel = accel;

      if (accel < _dynamicThreshold * 0.3) {
        final canCount = _lastJumpTime == null ||
            now.difference(_lastJumpTime!).inMilliseconds > _minJumpIntervalMs;

        if (canCount) {
          _lastJumpTime = now;
          _jumpPeaks.addLast(_peakAccel);
          if (_jumpPeaks.length > _peakHistorySize) _jumpPeaks.removeFirst();
          if (_jumpPeaks.isNotEmpty) {
            final avgPeak =
                _jumpPeaks.reduce((a, b) => a + b) / _jumpPeaks.length;
            _dynamicThreshold =
                (avgPeak * 0.5).clamp(_minThreshold, _maxThreshold);
          }
          _isInJump = false;
          _peakAccel = 0.0;
          return true;
        }
        _isInJump = false;
        _peakAccel = 0.0;
      }
    }
    return false;
  }
}
