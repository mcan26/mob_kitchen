import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/mob_colors.dart';
import '../providers/wireless_providers.dart';
import 'widgets/appliance_control_panel.dart';
import 'widgets/device_radar_tab.dart';
import 'widgets/live_telemetry_tab.dart';
import 'widgets/wifi_coop_tab.dart';

enum WirelessHubTab {
  radar('Device Radar', Icons.bluetooth_searching),
  appliances('Appliances', Icons.kitchen_outlined),
  telemetry('Live Telemetry', Icons.thermostat_outlined),
  coop('Wi-Fi Co-Op', Icons.wifi_tethering);

  const WirelessHubTab(this.label, this.icon);
  final String label;
  final IconData icon;
}

/// Cross-platform Bluetooth Low Energy (BLE 5.0) Smart Kitchen Appliances,
/// Thermometer / Scale Telemetry, and Wi-Fi LAN P2P Co-Op Synchronization Hub.
class SmartKitchenHubScreen extends ConsumerStatefulWidget {
  const SmartKitchenHubScreen({
    super.key,
    this.initialTab = WirelessHubTab.radar,
  });

  final WirelessHubTab initialTab;

  @override
  ConsumerState<SmartKitchenHubScreen> createState() =>
      _SmartKitchenHubScreenState();
}

class _SmartKitchenHubScreenState extends ConsumerState<SmartKitchenHubScreen> {
  late WirelessHubTab _selectedTab;
  final TextEditingController _peerIpController =
      TextEditingController(text: '192.168.1.55:8765');

  @override
  void initState() {
    super.initState();
    _selectedTab = widget.initialTab;
    Future.microtask(() {
      if (mounted) {
        ref
            .read(smartKitchenHubProvider.notifier)
            .refreshNativeNetworkDiagnostics();
      }
    });
  }

  @override
  void dispose() {
    _peerIpController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hubState = ref.watch(smartKitchenHubProvider);
    final notifier = ref.read(smartKitchenHubProvider.notifier);

    return Scaffold(
      backgroundColor: MobColors.background,
      appBar: AppBar(
        backgroundColor: MobColors.surface,
        title: const Text(
          'Smart Kitchen BLE & Wireless Hub',
          style: TextStyle(
            fontSize: 16.5,
            fontWeight: FontWeight.w800,
            color: MobColors.textPrimary,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: MobColors.textPrimary),
          onPressed: () => context.pop(),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: hubState.connectedDevicesCount > 0
                    ? MobColors.greenSurface
                    : MobColors.card,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: hubState.connectedDevicesCount > 0
                      ? MobColors.green
                      : MobColors.border,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    hubState.connectedDevicesCount > 0
                        ? Icons.bluetooth_connected
                        : Icons.bluetooth,
                    size: 14,
                    color: hubState.connectedDevicesCount > 0
                        ? MobColors.green
                        : MobColors.textSecondary,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '${hubState.connectedDevicesCount} Active',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      color: hubState.connectedDevicesCount > 0
                          ? MobColors.green
                          : MobColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            _buildTabBar(),
            Expanded(
              child: switch (_selectedTab) {
                WirelessHubTab.appliances => SmartAppliancesControlTab(
                    state: hubState,
                    notifier: notifier,
                  ),
                WirelessHubTab.radar => SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                    child: DeviceRadarTab(
                      state: hubState,
                      notifier: notifier,
                    ),
                  ),
                WirelessHubTab.telemetry => SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                    child: LiveTelemetryTab(
                      state: hubState,
                      notifier: notifier,
                    ),
                  ),
                WirelessHubTab.coop => SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                    child: WifiCoOpTab(
                      state: hubState,
                      notifier: notifier,
                      peerIpController: _peerIpController,
                    ),
                  ),
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTabBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: MobColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: MobColors.border),
        ),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: WirelessHubTab.values.map((tab) {
              final selected = _selectedTab == tab;
              return GestureDetector(
                onTap: () => setState(() => _selectedTab = tab),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: selected ? MobColors.primary : Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        tab.icon,
                        size: 15,
                        color:
                            selected ? Colors.white : MobColors.textSecondary,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        tab.label,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color:
                              selected ? Colors.white : MobColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ),
    );
  }
}
