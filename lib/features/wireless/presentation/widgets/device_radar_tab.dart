import 'package:flutter/material.dart';

import '../../../../core/theme/mob_colors.dart';
import '../../domain/entities/smart_kitchen_device.dart';
import '../../providers/wireless_providers.dart';
import 'real_ble_scanner_card.dart';
import 'wireless_badges.dart';

class DeviceRadarTab extends StatelessWidget {
  const DeviceRadarTab({
    super.key,
    required this.state,
    required this.notifier,
  });

  final SmartKitchenHubState state;
  final SmartKitchenHubNotifier notifier;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildArchitectureBanner(),
        const SizedBox(height: 14),
        RealBleHardwareScannerCard(state: state, notifier: notifier),
        const SizedBox(height: 18),
        const Text(
          'Discovered Kitchen Sensors & Nodes',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w800,
            color: MobColors.textPrimary,
          ),
        ),
        const SizedBox(height: 10),
        for (final device in state.devices)
          _DeviceCard(
            device: device,
            onToggleConnect: () => notifier.toggleDeviceConnection(device.id),
          ),
        const SizedBox(height: 8),
        _NativeDiagnosticsCard(state: state, notifier: notifier),
      ],
    );
  }

  Widget _buildArchitectureBanner() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1A2E3B), Color(0xFF1A1A24)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF2E5B78)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.radar, color: Color(0xFF48DBFB), size: 22),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Android & iOS Cross-Platform Wireless Bridge',
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w900,
                    color: MobColors.textPrimary,
                  ),
                ),
              ),
              ElevatedButton.icon(
                onPressed: state.isScanning ? null : notifier.scanForDevices,
                style: ElevatedButton.styleFrom(
                  backgroundColor: MobColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                icon: state.isScanning
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Icon(Icons.refresh, size: 16),
                label: Text(
                  state.isScanning ? 'Scanning...' : 'Scan Devices',
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            'Supports Bluetooth Low Energy (GATT 0x181A / 0x181D) and local Wi-Fi (WebSocket/UDP) protocols. Simulates real kitchen thermodynamics when hardware probes are offline.',
            style: TextStyle(
              fontSize: 12.5,
              color: MobColors.textSecondary,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}

class _NativeDiagnosticsCard extends StatelessWidget {
  const _NativeDiagnosticsCard({
    required this.state,
    required this.notifier,
  });

  final SmartKitchenHubState state;
  final SmartKitchenHubNotifier notifier;

  @override
  Widget build(BuildContext context) {
    final diag = state.nativeDiagnostics;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: MobColors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: MobColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.settings_input_antenna, color: MobColors.gold, size: 20),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Native OS Network & Radio Diagnostics (Android ConnectivityManager / iOS Network)',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w900,
                    color: MobColors.textPrimary,
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: notifier.refreshNativeNetworkDiagnostics,
                icon: const Icon(Icons.sync, size: 15, color: MobColors.primaryLight),
                label: const Text(
                  'Refresh',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: MobColors.primaryLight,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'MethodChannel: com.mobkitchen/native_network · ${diag.platform}',
            style: const TextStyle(fontSize: 11.5, color: MobColors.textSecondary),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              SmallSpecBadge(
                label: 'Transport: ${diag.transport}',
                color: diag.isConnected ? MobColors.green : MobColors.red,
              ),
              SmallSpecBadge(
                label: 'RSSI: ${diag.rssiDbm} dBm',
                color: MobColors.gold,
              ),
              SmallSpecBadge(
                label: '${diag.linkSpeedMbps} Mbps (${diag.frequencyBandLabel})',
                color: MobColors.primaryLight,
              ),
              SmallSpecBadge(
                label: 'IPv4: ${diag.ipv4Address}',
                color: MobColors.textPrimary,
              ),
              SmallSpecBadge(
                label: 'BT Radio: ${diag.bluetoothState}',
                color: diag.bluetoothState == 'ON' ? MobColors.green : MobColors.textSecondary,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DeviceCard extends StatelessWidget {
  const _DeviceCard({
    required this.device,
    required this.onToggleConnect,
  });

  final SmartKitchenDevice device;
  final VoidCallback onToggleConnect;

  @override
  Widget build(BuildContext context) {
    final icon = switch (device.type) {
      KitchenDeviceType.meatThermometer => Icons.thermostat,
      KitchenDeviceType.smartScale => Icons.scale_outlined,
      KitchenDeviceType.esp32SensorNode => Icons.developer_board,
      KitchenDeviceType.peerPhone => Icons.phone_iphone,
    };

    return RepaintBoundary(
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: MobColors.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: device.isConnected ? MobColors.green : MobColors.border,
            width: device.isConnected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: device.isConnected ? MobColors.greenSurface : MobColors.surface,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                icon,
                size: 22,
                color: device.isConnected ? MobColors.green : MobColors.primaryLight,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    device.name,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: MobColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    device.type.specSubtitle,
                    style: const TextStyle(fontSize: 11.5, color: MobColors.textSecondary),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      SmallSpecBadge(label: device.protocol.badge, color: MobColors.gold),
                      SmallSpecBadge(
                        label: '${device.rssiDbm} dBm (%${device.signalQualityPercent})',
                        color: MobColors.textSecondary,
                      ),
                      SmallSpecBadge(
                        label: '🔋 %${device.batteryPercent}',
                        color: MobColors.green,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            ElevatedButton(
              onPressed: onToggleConnect,
              style: ElevatedButton.styleFrom(
                backgroundColor: device.isConnected ? MobColors.surface : MobColors.primary,
                foregroundColor: device.isConnected ? MobColors.green : Colors.white,
                side: device.isConnected ? const BorderSide(color: MobColors.green) : null,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: Text(
                device.isConnected ? 'Connected ✓' : 'Connect',
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
