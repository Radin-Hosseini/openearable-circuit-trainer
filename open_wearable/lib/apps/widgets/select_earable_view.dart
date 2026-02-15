import 'package:flutter/material.dart';
import 'package:flutter_platform_widgets/flutter_platform_widgets.dart';
import 'package:open_earable_flutter/open_earable_flutter.dart';
import 'package:open_wearable/models/airpods_sensor_configuration_manager.dart';
import 'package:open_wearable/models/airpods_wearable.dart';
import 'package:open_wearable/view_models/sensor_configuration_provider.dart';
import 'package:open_wearable/view_models/wearables_provider.dart';
import 'package:provider/provider.dart';

class SelectEarableView extends StatefulWidget {
  /// Callback to start the app
  /// -- [wearable] the selected wearable
  /// returns a [Widget] of the home page of the app
  final Widget Function(Wearable, SensorConfigurationProvider) startApp;

  const SelectEarableView({super.key, required this.startApp});

  @override
  State<SelectEarableView> createState() => _SelectEarableViewState();
}

class _SelectEarableViewState extends State<SelectEarableView> {
  Wearable? _selectedWearable;

  @override
  Widget build(BuildContext context) {
    return PlatformScaffold(
      appBar: PlatformAppBar(
        title: PlatformText("Select Device"),
      ),
      body: Consumer(
        builder: (context, WearablesProvider wearablesProvider, child) {
          // Only show actually connected devices (including AirPods only when
          // they were connected via Connect Devices)
          final displayWearables = wearablesProvider.wearables.toList();
          return Column(
          children: [
            ListView.builder(
              shrinkWrap: true,
              physics: NeverScrollableScrollPhysics(),
              itemCount: displayWearables.length,
              itemBuilder: (context, index) {
                Wearable wearable = displayWearables[index];
                return PlatformListTile(
                  title: PlatformText(wearable.name),
                  subtitle: PlatformText(wearable.deviceId),
                  trailing:
                      _selectedWearable == wearable ? Icon(Icons.check) : null,
                  onTap: () => setState(() {
                    _selectedWearable = wearable;
                  }),
                );
              },
            ),
            PlatformElevatedButton(
              child: PlatformText("Start App"),
              onPressed: () {
                if (_selectedWearable != null) {
                  Navigator.push(
                    context,
                    platformPageRoute(
                      context: context,
                      builder: (context) {
                        // For AirPods, create a dummy SensorConfigurationProvider
                        SensorConfigurationProvider configProvider;
                        if (_selectedWearable is AirPodsWearable) {
                          // AirPods don't need sensor configuration, use dummy manager
                          configProvider = SensorConfigurationProvider(
                            sensorConfigurationManager:
                                AirPodsSensorConfigurationManager(),
                          );
                        } else {
                          configProvider =
                              wearablesProvider.getSensorConfigurationProvider(
                                  _selectedWearable!,);
                        }

                        return ChangeNotifierProvider.value(
                          value: configProvider,
                          child: widget.startApp(
                            _selectedWearable!,
                            configProvider,
                          ),
                        );
                      },
                    ),
                  );
                }
              },
            ),
          ],
        );
        },
      ),
    );
  }
}
