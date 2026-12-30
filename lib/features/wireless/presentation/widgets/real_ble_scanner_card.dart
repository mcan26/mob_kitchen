import 'package:flutter/material.dart';

import '../../../../core/theme/mob_colors.dart';
import '../../domain/entities/smart_kitchen_device.dart';
import '../../providers/wireless_providers.dart';
import 'wireless_badges.dart';

/// Real physical Bluetooth Low Energy (BLE 5.0) scanner and GATT characteristic writer
/// displayed inside the Device Radar tab.
class RealBleHardwareScannerCard extends StatelessWidget {
  const RealBleHardwareScannerCard({
    super.key,
    required this.state,
    required this.notifier,
  });

  final SmartKitchenHubState state;
  final SmartKitchenHubNotifier notifier;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: MobColors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: state.isRealBleScanning
              ? const Color(0xFF48DBFB)
              : MobColors.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.bluetooth_searching,
                color: Color(0xFF48DBFB),
                size: 20,
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Real BLE 5.0 Hardware Scanner & GATT Control',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    color: MobColors.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton.icon(
                onPressed: state.isRealBleScanning
                    ? notifier.stopRealBleScan
                    : () => notifier.startRealBleScan(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: state.isRealBleScanning
                      ? MobColors.red
                      : const Color(0xFF1F6FEB),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                icon: state.isRealBleScanning
                    ? const SizedBox(
                        width: 13,
                        height: 13,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.bluetooth, size: 15),
                label: Text(
                  state.isRealBleScanning ? 'Stop BLE' : 'Scan Real BLE',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            state.bleStatusMessage,
            style: const TextStyle(
              fontSize: 12,
              color: MobColors.textSecondary,
            ),
          ),
          if (state.realBlePeripherals.isEmpty) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: MobColors.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: MobColors.border),
              ),
              child: const Text(
                'Tap "Scan Real BLE" on an Android or iOS phone to discover nearby BLE kitchen sensors, ESP32 relay hubs (0xFFE0), or custom GATT devices and bind them to Appliances.',
                style: TextStyle(
                  fontSize: 11.5,
                  color: MobColors.textSecondary,
                  height: 1.4,
                ),
              ),
            ),
          ] else ...[
            const SizedBox(height: 12),
            for (final peripheral in state.realBlePeripherals)
              _RealBlePeripheralTile(
                peripheral: peripheral,
                appliances: state.appliances,
                notifier: notifier,
              ),
          ],
        ],
      ),
    );
  }
}

class _RealBlePeripheralTile extends StatelessWidget {
  const _RealBlePeripheralTile({
    required this.peripheral,
    required this.appliances,
    required this.notifier,
  });

  final DiscoveredBlePeripheral peripheral;
  final List<SmartKitchenAppliance> appliances;
  final SmartKitchenHubNotifier notifier;

  @override
  Widget build(BuildContext context) {
    final boundAppliance = peripheral.boundApplianceId == null
        ? null
        : appliances
            .where((a) => a.id == peripheral.boundApplianceId)
            .firstOrNull;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: MobColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: peripheral.isConnected ? MobColors.green : MobColors.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                peripheral.isConnected
                    ? Icons.bluetooth_connected
                    : Icons.bluetooth,
                color: peripheral.isConnected
                    ? MobColors.green
                    : const Color(0xFF48DBFB),
                size: 20,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      peripheral.name,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: MobColors.textPrimary,
                      ),
                    ),
                    Text(
                      '${peripheral.id} · ${peripheral.rssiDbm} dBm',
                      style: const TextStyle(
                        fontSize: 11,
                        color: MobColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              OutlinedButton(
                onPressed: () =>
                    notifier.toggleRealBlePeripheralConnection(peripheral.id),
                style: OutlinedButton.styleFrom(
                  foregroundColor:
                      peripheral.isConnected ? MobColors.green : Colors.white,
                  side: BorderSide(
                    color: peripheral.isConnected
                        ? MobColors.green
                        : MobColors.primary,
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                ),
                child: Text(
                  peripheral.isConnected ? 'Disconnect' : 'Connect GATT',
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              if (peripheral.supportsKitchenControl)
                const WirelessTinyPill(
                  label: '0xFFE0 Control',
                  color: MobColors.green,
                ),
              if (peripheral.supportsThermometer)
                const WirelessTinyPill(
                  label: '0x181A Thermo',
                  color: MobColors.primaryLight,
                ),
              if (peripheral.supportsScale)
                const WirelessTinyPill(
                  label: '0x181D Scale',
                  color: MobColors.gold,
                ),
              if (peripheral.writableCharacteristics.isNotEmpty)
                WirelessTinyPill(
                  label:
                      '${peripheral.writableCharacteristics.length} Writable GATT',
                  color: const Color(0xFF48DBFB),
                ),
              if (boundAppliance != null)
                WirelessTinyPill(
                  label: 'Bound -> ${boundAppliance.name}',
                  color: MobColors.gold,
                ),
            ],
          ),
          if (peripheral.isConnected) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _showBindApplianceSheet(context),
                    icon: const Icon(Icons.link, size: 14),
                    label: const Text(
                      'Bind to Appliance',
                      style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
                if (peripheral.writableCharacteristics.isNotEmpty) ...[
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _showRawHexWriteDialog(context),
                      icon: const Icon(Icons.terminal, size: 14),
                      label: const Text(
                        'Raw GATT Write',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }

  void _showBindApplianceSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: MobColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Bind ${peripheral.name} to Kitchen Appliance',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    color: MobColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 10),
                for (final app in appliances)
                  ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      applianceIconForType(app.type),
                      color: MobColors.primaryLight,
                    ),
                    title: Text(
                      app.name,
                      style: const TextStyle(
                        color: MobColors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: Text(
                      app.type.subtitle,
                      style: const TextStyle(
                        color: MobColors.textSecondary,
                        fontSize: 11,
                      ),
                    ),
                    onTap: () {
                      notifier.bindRealBlePeripheralToAppliance(
                        peripheralId: peripheral.id,
                        applianceId: app.id,
                      );
                      Navigator.of(ctx).pop();
                    },
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showRawHexWriteDialog(BuildContext context) {
    final firstPair = peripheral.writableCharacteristics.first.split('|');
    var selectedPair = peripheral.writableCharacteristics.first;
    final hexController = TextEditingController(text: 'A5 01 01 01 08 07 00 AB');

    showDialog<void>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return AlertDialog(
              backgroundColor: MobColors.surface,
              title: const Text(
                'Write Raw BLE GATT HEX',
                style: TextStyle(color: MobColors.textPrimary, fontSize: 16),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DropdownButton<String>(
                    isExpanded: true,
                    dropdownColor: MobColors.card,
                    value: selectedPair,
                    style: const TextStyle(
                      color: MobColors.textPrimary,
                      fontSize: 11,
                    ),
                    items: peripheral.writableCharacteristics
                        .map(
                          (pair) => DropdownMenuItem(
                            value: pair,
                            child: Text(
                              pair.split('|').last,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (val) {
                      if (val != null) {
                        setDialogState(() => selectedPair = val);
                      }
                    },
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: hexController,
                    style: const TextStyle(
                      color: MobColors.textPrimary,
                      fontFamily: 'monospace',
                      fontSize: 13,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'HEX Bytes (e.g. A5 01 01 01 08 07 00 AB)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    final parts = selectedPair.split('|');
                    final svc = parts.isNotEmpty ? parts[0] : firstPair[0];
                    final chr = parts.length > 1 ? parts[1] : firstPair[1];
                    try {
                      await notifier.sendRawBleGattHex(
                        peripheralId: peripheral.id,
                        serviceUuid: svc,
                        characteristicUuid: chr,
                        hexPayload: hexController.text,
                      );
                      if (ctx.mounted) Navigator.of(ctx).pop();
                    } catch (_) {}
                  },
                  child: const Text('Send GATT Write'),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
