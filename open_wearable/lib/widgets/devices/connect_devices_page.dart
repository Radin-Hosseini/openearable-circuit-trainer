import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_platform_widgets/flutter_platform_widgets.dart';
import 'package:open_earable_flutter/open_earable_flutter.dart' hide logger;
import 'package:open_wearable/models/airpods_wearable.dart';
import 'package:open_wearable/view_models/wearables_provider.dart';
import 'package:open_wearable/widgets/fota/fota_warning_page.dart';
import 'package:provider/provider.dart';

import '../../models/logger.dart';
import '../../models/wearable_connector.dart';

/// Page for connecting to devices
///
/// All BLE devices are listed and tapping on it will connect to the device.
/// Connected Wearables are added to the [WearablesProvider].
class ConnectDevicesPage extends StatefulWidget {
  const ConnectDevicesPage({super.key});

  @override
  State<ConnectDevicesPage> createState() => _ConnectDevicesPageState();
}

class _ConnectDevicesPageState extends State<ConnectDevicesPage> {
  final WearableManager _wearableManager = WearableManager();
  StreamSubscription? _scanSubscription;

  List<DiscoveredDevice> discoveredDevices = [];
  Map<String, bool> connectingDevices = {};
  bool _isConnectingAirPods = false;

  @override
  void initState() {
    super.initState();
    _startScanning();
  }

  @override
  Widget build(BuildContext context) {
    final WearablesProvider wearablesProvider =
        Provider.of<WearablesProvider>(context);

    List<Widget> connectedDevicesWidgets =
        wearablesProvider.wearables.map((wearable) {
      return PlatformListTile(
        title: PlatformText(wearable.name),
        subtitle: PlatformText(wearable.deviceId),
        trailing: Icon(PlatformIcons(context).checkMark),
      );
    }).toList();
    List<Widget> discoveredDevicesWidgets = discoveredDevices.map((device) {
      return PlatformListTile(
        title: PlatformText(device.name),
        subtitle: PlatformText(device.id),
        trailing: _buildTrailingWidget(device.id),
        onTap: () {
          _connectToDevice(device, context);
        },
      );
    }).toList();

    return PlatformScaffold(
      appBar: PlatformAppBar(
        title: PlatformText('Connect Devices'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(10.0),
        child: ListView(
          shrinkWrap: true,
          children: [
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: PlatformText(
                'Connected Devices',
                style: Theme.of(context).textTheme.titleSmall,
              ),
            ),
            ...connectedDevicesWidgets,
            // AirPods section (iOS only)
            if (Platform.isIOS) ...[
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: PlatformText(
                  'AirPods',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ),
              _buildAirPodsRow(wearablesProvider),
            ],
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: PlatformText(
                'Discovered Devices',
                style: Theme.of(context).textTheme.titleSmall,
              ),
            ),
            ...discoveredDevicesWidgets,
            PlatformElevatedButton(
              onPressed: _startScanning,
              child: PlatformText('Scan'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTrailingWidget(String id) {
    if (connectingDevices[id] == true) {
      return SizedBox(
        height: 24,
        width: 24,
        child: PlatformCircularProgressIndicator(),
      );
    }
    return const SizedBox.shrink();
  }

  Widget _buildAirPodsRow(WearablesProvider wearablesProvider) {
    final airPods = AirPodsWearable();
    final isConnected = wearablesProvider.wearables.any(
      (w) => w.deviceId == airPods.deviceId,
    );

    return PlatformListTile(
      title: PlatformText('AirPods Pro'),
      subtitle:
          PlatformText(isConnected ? 'Verbunden' : 'Tippen zum Verbinden'),
      trailing: _isConnectingAirPods
          ? const SizedBox(
              height: 24,
              width: 24,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : isConnected
              ? Icon(PlatformIcons(context).checkMark)
              : null,
      onTap: isConnected || _isConnectingAirPods
          ? null
          : () => _connectAirPods(wearablesProvider),
    );
  }

  Future<void> _connectAirPods(WearablesProvider wearablesProvider) async {
    setState(() {
      _isConnectingAirPods = true;
    });

    try {
      final airPods = AirPodsWearable();
      final connected = await airPods.connect();

      if (connected) {
        wearablesProvider.addWearable(airPods);
        logger.i('AirPods connected successfully');
      } else {
        if (mounted) {
          showDialog(
            context: context,
            builder: (context) => PlatformAlertDialog(
              title: PlatformText('AirPods nicht gefunden'),
              content: PlatformText(
                'Stelle sicher, dass deine AirPods verbunden sind und du sie trägst.',
              ),
              actions: [
                PlatformTextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: PlatformText('OK'),
                ),
              ],
            ),
          );
        }
      }
    } catch (e) {
      logger.e('Failed to connect AirPods: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isConnectingAirPods = false;
        });
      }
    }
  }

  void _startScanning() async {
    _wearableManager.startScan();
    _scanSubscription?.cancel();
    _scanSubscription = _wearableManager.scanStream.listen((incomingDevice) {
      if (incomingDevice.name.isNotEmpty &&
          !discoveredDevices.any((device) => device.id == incomingDevice.id)) {
        logger.d('Discovered device: ${incomingDevice.name}');
        setState(() {
          discoveredDevices.add(incomingDevice);
        });
      }
    });
  }

  Future<void> _connectToDevice(
    DiscoveredDevice device,
    BuildContext context,
  ) async {
    setState(() {
      connectingDevices[device.id] = true;
    });

    try {
      WearableConnector connector = context.read<WearableConnector>();
      Wearable wearable = await connector.connect(device);
      setState(() {
        discoveredDevices.remove(device);
      });
      checkForNewerFirmware(wearable);
    } catch (e) {
      logger.e('Failed to connect to device: ${device.name}, error: $e');
    } finally {
      setState(() {
        connectingDevices.remove(device.id);
      });
    }
  }

  void checkForNewerFirmware(Wearable wearable) async {
    // TODO: move this to wearablesProvider
    logger.d('Checking for newer firmware for ${wearable.name}');
    if (wearable is DeviceFirmwareVersion) {
      final currentVersion =
          await (wearable as DeviceFirmwareVersion).readDeviceFirmwareVersion();
      if (currentVersion == null || currentVersion.isEmpty) {
        return;
      }
      final firmwareImageRepository = FirmwareImageRepository();
      var latestVersion = await firmwareImageRepository
          .getLatestFirmwareVersion()
          .then((version) => version.toString());
      if (firmwareImageRepository.isNewerVersion(
        latestVersion,
        currentVersion,
      )) {
        print("Checking");
        if (!mounted) return;
        showDialog(
          context: context,
          builder: (context) => PlatformAlertDialog(
            title: PlatformText('Firmware Update Available'),
            content: PlatformText(
              'A newer firmware version ($latestVersion) is available. You are using version $currentVersion.',
            ),
            actions: [
              PlatformTextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: PlatformText('Later'),
              ),
              PlatformTextButton(
                onPressed: () {
                  Provider.of<FirmwareUpdateRequestProvider>(
                    context,
                    listen: false,
                  ).setSelectedPeripheral(wearable);
                  Navigator.of(context).pop();
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const FotaWarningPage(),
                    ),
                  );
                },
                child: PlatformText('Update Now'),
              ),
            ],
          ),
        );
      }
    }
  }

  @override
  void dispose() {
    _scanSubscription?.cancel();
    super.dispose();
  }
}
