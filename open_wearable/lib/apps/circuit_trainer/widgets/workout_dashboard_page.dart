// Circuit Trainer: Workout Dashboard Page.
//
// Part of the Circuit Trainer module. This file contains page-level UI and user flow widgets.
import 'package:flutter/material.dart';
import 'package:open_earable_flutter/open_earable_flutter.dart';
import 'package:open_wearable/apps/circuit_trainer/model/circuit_config_repository.dart';
import 'package:open_wearable/apps/circuit_trainer/widgets/circuit_config_bottom_sheet.dart';
import 'package:open_wearable/apps/circuit_trainer/widgets/goals_page.dart';
import 'package:open_wearable/apps/circuit_trainer/widgets/workout_history_page.dart';
import 'package:open_wearable/apps/circuit_trainer/widgets/workout_start_page.dart';
import 'package:open_wearable/view_models/sensor_configuration_provider.dart';

class WorkoutDashboardPage extends StatefulWidget {
  final Wearable wearable;
  final SensorConfigurationProvider sensorConfigProvider;

  const WorkoutDashboardPage({
    super.key,
    required this.wearable,
    required this.sensorConfigProvider,
  });

  @override
  State<WorkoutDashboardPage> createState() => _WorkoutDashboardPageState();
}

class _WorkoutDashboardPageState extends State<WorkoutDashboardPage> {
  int _index = 0;
  int _refreshCounter = 0;

  void _refresh() => setState(() => _refreshCounter++);

  void _openEditSheet() async {
    final config = await CircuitConfigRepository.loadConfig();
    if (!mounted) return;
    await CircuitConfigBottomSheet.show(
      context,
      initialConfig: config,
      onSaved: _refresh,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Workout'),
      ),
      body: IndexedStack(
        index: _index,
        children: [
          WorkoutStartPage(
            wearable: widget.wearable,
            sensorConfigProvider: widget.sensorConfigProvider,
            onRefresh: _refresh,
            onEdit: _openEditSheet,
            refreshKey: _refreshCounter,
          ),
          WorkoutHistoryPage(
              key: ValueKey(_refreshCounter), onRefresh: _refresh),
          GoalsPage(refreshKey: _refreshCounter, onRefresh: _refresh),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _index,
        onTap: (i) => setState(() => _index = i),
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.fitness_center),
            label: 'Workout',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.bar_chart),
            label: 'Stats',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.flag),
            label: 'Goals',
          ),
        ],
      ),
    );
  }
}
