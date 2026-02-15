// Circuit Trainer: Circuit Training Page.
//
// Part of the Circuit Trainer module. This file contains page-level UI and user flow widgets.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_airpods/flutter_airpods.dart';
import 'package:flutter_airpods/models/device_motion_data.dart';
import 'package:open_earable_flutter/open_earable_flutter.dart';
import 'package:open_wearable/apps/circuit_trainer/model/circuit_config.dart';
import 'package:open_wearable/apps/circuit_trainer/model/exercise_detector.dart';
import 'package:open_wearable/apps/circuit_trainer/model/exercise_type.dart';
import 'package:open_wearable/apps/circuit_trainer/model/workout_history_repository.dart';
import 'package:open_wearable/apps/circuit_trainer/model/workout_record.dart';
import 'package:open_wearable/apps/circuit_trainer/model/workout_summary.dart';
import 'package:open_wearable/apps/circuit_trainer/widgets/shared/training_layout.dart';
import 'package:open_wearable/apps/circuit_trainer/widgets/training/training_countdown_view.dart';
import 'package:open_wearable/apps/circuit_trainer/widgets/training/training_finish_view.dart';
import 'package:open_wearable/apps/circuit_trainer/widgets/training/training_rest_timer_ring.dart';
import 'package:open_wearable/models/airpods_wearable.dart';
import 'package:open_wearable/view_models/sensor_configuration_provider.dart';

enum _Phase { countdown, work, rest, finished }

class CircuitTrainingPage extends StatefulWidget {
  final Wearable wearable;
  final SensorConfigurationProvider sensorConfigProvider;
  final CircuitConfig config;

  const CircuitTrainingPage({
    super.key,
    required this.wearable,
    required this.sensorConfigProvider,
    required this.config,
  });

  @override
  State<CircuitTrainingPage> createState() => _CircuitTrainingPageState();
}

class _CircuitTrainingPageState extends State<CircuitTrainingPage> {
  _Phase _phase = _Phase.countdown;
  int _countdownValue = 3;
  int _currentSet = 0;
  int _currentExerciseIndex = 0;
  final Map<ExerciseType, int> _repsPerExercise = {};
  int _setsCompletedCount = 0;
  int _restSecondsLeft = 0;
  int _restTotalSeconds = 1;
  bool _isPaused = false;
  bool _isNewPersonalBest = false;
  Duration _elapsedTime = Duration.zero;
  DateTime? _trackingStartTime;

  Timer? _timer;
  StreamSubscription<DeviceMotionData>? _motionSubscription;
  final Map<ExerciseType, ExerciseDetector> _detectors = {};

  late List<CircuitExercise> _enabledExercises;
  CircuitExercise get _currentExercise =>
      _enabledExercises[_currentExerciseIndex];

  void _cancelTimer() {
    _timer?.cancel();
    _timer = null;
  }

  void _startElapsedTimer() {
    _cancelTimer();
    _timer = Timer.periodic(const Duration(milliseconds: 100), (_) {
      if (!_isPaused) {
        setState(() => _elapsedTime += const Duration(milliseconds: 100));
      }
    });
  }

  @override
  void initState() {
    super.initState();
    _enabledExercises = widget.config.enabledExercises;
    _detectors[ExerciseType.pushUp] = PushUpDetector();
    _detectors[ExerciseType.squat] = SquatDetector();
    _detectors[ExerciseType.jumpRope] = JumpRopeDetector();
    for (final t in ExerciseType.values) {
      _repsPerExercise[t] = 0;
    }
    _restSecondsLeft = widget.config.restBetweenExercisesSeconds;
    _startCountdown();
  }

  @override
  void dispose() {
    _cancelTimer();
    _motionSubscription?.cancel();
    super.dispose();
  }

  Future<void> _startCountdown() async {
    setState(() {
      _phase = _Phase.countdown;
      _countdownValue = 3;
    });

    for (int i = 3; i >= 1; i--) {
      setState(() => _countdownValue = i);
      await Future.delayed(const Duration(seconds: 1));
    }

    setState(() => _countdownValue = 0); // "Go!"
    await Future.delayed(const Duration(milliseconds: 500));

    if (!mounted) return;
    setState(() {
      _phase = _Phase.work;
      _currentSet = 0;
      _currentExerciseIndex = 0;
      _trackingStartTime = DateTime.now();
    });
    _startWorkPhase();
  }

  void _startWorkPhase() {
    if (_isPaused) return;

    if (_currentExerciseIndex == 0) {
      for (final ex in _enabledExercises) {
        _repsPerExercise[ex.type] = 0;
      }
    }

    final detector = _detectors[_currentExercise.type];
    detector?.reset();
    detector?.setTrackingStartTime(_trackingStartTime);

    // Use AirPods motion stream when the selected device is AirPods (by type or
    // deviceId, in case the wearable reference is wrapped or type is lost).
    final isAirPods = widget.wearable is AirPodsWearable ||
        widget.wearable.deviceId == 'airpods-pro-motion';
    if (isAirPods) {
      _motionSubscription?.cancel();
      _motionSubscription = FlutterAirpods.getAirPodsDeviceMotionUpdates.listen(
        _onMotionData,
        onError: (_) {},
      );
    }

    _startElapsedTimer();
  }

  void _onMotionData(DeviceMotionData motionData) {
    if (!_isPaused && _phase == _Phase.work) {
      final detector = _detectors[_currentExercise.type];
      final detected = detector?.process(motionData, DateTime.now()) ?? false;
      if (detected) {
        setState(() {
          final current = _repsPerExercise[_currentExercise.type] ?? 0;
          _repsPerExercise[_currentExercise.type] = current + 1;
        });
        if (_currentReps >= _targetReps) {
          _advanceToNext();
        }
      }
    }
  }

  void _skipToNextPhase() {
    if (_phase == _Phase.rest) {
      _cancelTimer();
      setState(() {
        _restSecondsLeft = 0;
        _phase = _Phase.work;
        _trackingStartTime = DateTime.now();
      });
      _startWorkPhase();
    } else {
      _advanceToNext();
    }
  }

  void _advanceToNext() {
    if (_currentExerciseIndex < _enabledExercises.length - 1) {
      setState(() {
        _currentExerciseIndex++;
        _phase = _Phase.rest;
        _restSecondsLeft = widget.config.restBetweenExercisesSeconds;
        _restTotalSeconds = widget.config.restBetweenExercisesSeconds;
      });
      _motionSubscription?.cancel();
      _startRestPhase();
    } else {
      _finishSet();
    }
  }

  void _finishSet() {
    _setsCompletedCount++;

    if (_currentSet < widget.config.sets - 1) {
      setState(() {
        _currentSet++;
        _currentExerciseIndex = 0;
        _phase = _Phase.rest;
        _restSecondsLeft = widget.config.restBetweenSetsSeconds;
        _restTotalSeconds = widget.config.restBetweenSetsSeconds;
      });
      _startRestPhase();
    } else {
      _finishWorkout();
    }
  }

  void _startRestPhase() {
    _cancelTimer();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_isPaused) return;
      setState(() {
        _restSecondsLeft--;
        _elapsedTime += const Duration(seconds: 1);
      });
      if (_restSecondsLeft <= 0) {
        _cancelTimer();
        setState(() => _phase = _Phase.work);
        _trackingStartTime = DateTime.now();
        _startWorkPhase();
      }
    });
  }

  Future<void> _finishWorkout() async {
    _cancelTimer();
    _motionSubscription?.cancel();

    final summary = _buildSummary();
    final record = WorkoutRecord(
      timestamp: DateTime.now(),
      totalTimeSeconds: summary.totalTime.inSeconds,
      totalReps: summary.totalReps,
      setsCompleted: summary.setsCompleted,
      totalSets: summary.totalSets,
      repsPerExercise: {
        for (final e in summary.repsPerExercise) e.type.displayName: e.reps,
      },
    );
    final isNewPB =
        await WorkoutHistoryRepository.saveWorkoutAndCheckPB(record);

    if (mounted) {
      setState(() {
        _phase = _Phase.finished;
        _isNewPersonalBest = isNewPB;
      });
    }
  }

  int get _currentReps => _repsPerExercise[_currentExercise.type] ?? 0;
  int get _targetReps => _currentExercise.reps;

  void _resetToCountdown() {
    _cancelTimer();
    _motionSubscription?.cancel();
    setState(() {
      _phase = _Phase.countdown;
      _currentSet = 0;
      _currentExerciseIndex = 0;
      _repsPerExercise.clear();
      for (final t in ExerciseType.values) {
        _repsPerExercise[t] = 0;
      }
      _setsCompletedCount = 0;
      _restSecondsLeft = widget.config.restBetweenExercisesSeconds;
      _restTotalSeconds = widget.config.restBetweenExercisesSeconds;
      _isPaused = false;
      _elapsedTime = Duration.zero;
      for (final detector in _detectors.values) {
        detector.reset();
      }
    });
    _startCountdown();
  }

  WorkoutSummary _buildSummary() {
    final totalReps = _repsPerExercise.values.fold(0, (a, b) => a + b);
    final repsPerExerciseList = _repsPerExercise.entries
        .where((e) => e.value > 0)
        .map((e) => ExerciseReps(type: e.key, reps: e.value))
        .toList();
    return WorkoutSummary(
      totalTime: _elapsedTime,
      totalReps: totalReps,
      setsCompleted: _setsCompletedCount,
      totalSets: widget.config.sets,
      repsPerExercise: repsPerExerciseList,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (_phase == _Phase.countdown) {
      return TrainingCountdownView(countdownValue: _countdownValue);
    }

    if (_phase == _Phase.finished) {
      return TrainingFinishView(
        summary: _buildSummary(),
        isNewPersonalBest: _isNewPersonalBest,
        wearable: widget.wearable,
        sensorConfigProvider: widget.sensorConfigProvider,
        config: widget.config,
      );
    }

    final isWork = _phase == _Phase.work;
    final accentColor =
        isWork ? theme.colorScheme.primary : theme.colorScheme.tertiary;

    return Scaffold(
      backgroundColor: theme.colorScheme.surfaceContainerLowest,
      appBar: AppBar(
        title: const Text('Circuit Training'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
        scrolledUnderElevation: 0,
        systemOverlayStyle: SystemUiOverlayStyle.dark,
      ),
      body: Container(
        color: theme.colorScheme.surfaceContainerLowest,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(
                horizontal: TrainingLayout.paddingPage),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: TrainingLayout.spacingSm),
                _buildTopBar(theme, isWork, accentColor),
                const SizedBox(height: TrainingLayout.spacingLg),
                Expanded(
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (isWork)
                          SizedBox(
                            width: TrainingLayout.circleSize,
                            height: TrainingLayout.circleSize,
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                Container(
                                  width: TrainingLayout.circleSize,
                                  height: TrainingLayout.circleSize,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: accentColor.withValues(alpha: 0.08),
                                    border: Border.all(
                                      color: accentColor.withValues(alpha: 0.4),
                                      width: 3,
                                    ),
                                  ),
                                ),
                                Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      '$_currentReps / $_targetReps',
                                      style: theme.textTheme.displayMedium
                                          ?.copyWith(
                                        fontSize:
                                            TrainingLayout.mainValueFontSize,
                                        fontWeight: FontWeight.bold,
                                        fontFeatures: const [
                                          FontFeature.tabularFigures()
                                        ],
                                        color: accentColor,
                                        height: 1.0,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      _currentExercise.type.displayName,
                                      style:
                                          theme.textTheme.titleLarge?.copyWith(
                                        fontSize:
                                            TrainingLayout.exerciseNameFontSize,
                                        fontWeight: FontWeight.w600,
                                        color: theme.colorScheme.onSurface,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          )
                        else
                          TrainingRestTimerRing(
                            restSecondsLeft: _restSecondsLeft,
                            restTotalSeconds: _restTotalSeconds,
                            nextExerciseName: _currentExercise.type.displayName,
                            accentColor: accentColor,
                          ),
                        const SizedBox(height: TrainingLayout.spacingMd),
                        Text(
                          isWork ? 'Counting…' : 'Resting…',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontSize: 16,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: TrainingLayout.spacingMd),
                _buildBottomControlBar(theme),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar(ThemeData theme, bool isWork, Color accentColor) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: TrainingLayout.spacingMd,
        vertical: TrainingLayout.spacingSm,
      ),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(TrainingLayout.radiusSm),
        border: Border.all(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Text(
            'Set ${_currentSet + 1} / ${widget.config.sets}',
            style: theme.textTheme.titleMedium?.copyWith(
              fontSize: TrainingLayout.setLabelFontSize,
              fontWeight: FontWeight.w600,
              color: theme.colorScheme.onSurface,
            ),
          ),
          const Spacer(),
          _buildPhaseBadge(
            theme,
            isWork ? 'WORK' : 'REST',
            accentColor,
          ),
          const Spacer(),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.timer_outlined,
                size: 22,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 6),
              Text(
                _formatDuration(_elapsedTime),
                style: theme.textTheme.titleLarge?.copyWith(
                  fontSize: TrainingLayout.timerFontSize,
                  fontWeight: FontWeight.bold,
                  fontFeatures: const [FontFeature.tabularFigures()],
                  color: theme.colorScheme.onSurface,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBottomControlBar(ThemeData theme) {
    const double buttonMinHeight = 72;

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: TrainingLayout.spacingXs,
          vertical: TrainingLayout.spacingMd,
        ),
        child: Row(
          children: [
            Expanded(
              flex: 1,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 80),
                child: SizedBox(
                  height: buttonMinHeight,
                  child: OutlinedButton(
                    onPressed: _resetToCountdown,
                    style: OutlinedButton.styleFrom(
                      shape: RoundedRectangleBorder(
                        borderRadius:
                            BorderRadius.circular(TrainingLayout.radiusMd),
                      ),
                      side: BorderSide(color: theme.colorScheme.outline),
                      textStyle: TextStyle(
                        fontSize: TrainingLayout.buttonFontSize,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: const Text('Reset'),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: TrainingLayout.spacingSm),
            Expanded(
              flex: 2,
              child: SizedBox(
                height: buttonMinHeight,
                child: ElevatedButton(
                  onPressed: () {
                    setState(() => _isPaused = !_isPaused);
                    if (!_isPaused && _phase == _Phase.work) {
                      _startWorkPhase();
                    } else if (!_isPaused && _phase == _Phase.rest) {
                      _startRestPhase();
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: theme.colorScheme.primary,
                    foregroundColor: theme.colorScheme.onPrimary,
                    shape: RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius.circular(TrainingLayout.radiusMd),
                    ),
                    textStyle: TextStyle(
                      fontSize: TrainingLayout.buttonFontSize,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(_isPaused ? 'Resume' : 'Pause'),
                  ),
                ),
              ),
            ),
            const SizedBox(width: TrainingLayout.spacingSm),
            Expanded(
              flex: 1,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 80),
                child: SizedBox(
                  height: buttonMinHeight,
                  child: OutlinedButton(
                    onPressed: _skipToNextPhase,
                    style: OutlinedButton.styleFrom(
                      shape: RoundedRectangleBorder(
                        borderRadius:
                            BorderRadius.circular(TrainingLayout.radiusMd),
                      ),
                      side: BorderSide(color: theme.colorScheme.outline),
                      textStyle: TextStyle(
                        fontSize: TrainingLayout.buttonFontSize,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: const Text('Skip'),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPhaseBadge(ThemeData theme, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: TrainingLayout.spacingMd,
        vertical: TrainingLayout.spacingSm,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(TrainingLayout.radiusSm),
        border: Border.all(color: color, width: 2),
      ),
      child: Text(
        label,
        style: theme.textTheme.labelLarge?.copyWith(
          fontSize: TrainingLayout.phaseBadgeFontSize,
          fontWeight: FontWeight.bold,
          letterSpacing: 1.2,
          color: color,
        ),
      ),
    );
  }

  String _formatDuration(Duration d) {
    final m = d.inMinutes;
    final s = d.inSeconds % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }
}
