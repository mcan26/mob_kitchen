import 'package:flutter/material.dart';

import '../../../../core/theme/mob_colors.dart';
import '../../domain/entities/smart_kitchen_device.dart';
import '../../providers/wireless_providers.dart';
import 'appliance_control_card.dart';
import 'wireless_badges.dart';

export 'real_ble_scanner_card.dart';

/// Smart Kitchen Appliances Control Tab (Oven, Airfryer, Induction Hob,
/// Sous-Vide, Smart Kettle, Range Hood) with BLE GATT 0xFFE0/0xFF01 binary writes.
class SmartAppliancesControlTab extends StatelessWidget {
  const SmartAppliancesControlTab({
    super.key,
    required this.state,
    required this.notifier,
  });

  final SmartKitchenHubState state;
  final SmartKitchenHubNotifier notifier;

  @override
  Widget build(BuildContext context) {
    final hasTxLog = state.recentBleCommands.isNotEmpty;
    final totalItems = 1 + state.appliances.length + (hasTxLog ? 1 : 0);

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      cacheExtent: 260,
      itemCount: totalItems,
      itemBuilder: (context, index) {
        if (index == 0) {
          return _buildTopSummaryBanner();
        }

        final applianceIdx = index - 1;
        if (applianceIdx < state.appliances.length) {
          final appliance = state.appliances[applianceIdx];
          return ApplianceControlCard(
            key: ValueKey(appliance.id),
            appliance: appliance,
            notifier: notifier,
          );
        }

        return _buildRecentTxLog();
      },
    );
  }

  Widget _buildTopSummaryBanner() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF281914), Color(0xFF1A1A24)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: state.hasActiveAppliances
                ? MobColors.primary
                : MobColors.border,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.kitchen,
                  color: MobColors.primaryLight,
                  size: 22,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'BLE Smart Kitchen Appliances',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                          color: MobColors.textPrimary,
                        ),
                      ),
                      Text(
                        '${state.activeAppliancesCount} / ${state.appliances.length} active · GATT 0xFFE0 -> 0xFF01 Write',
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: MobColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: state.hasActiveAppliances
                      ? notifier.emergencyStopAllAppliances
                      : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: MobColors.red,
                    disabledBackgroundColor: MobColors.surface,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 9,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  icon: const Icon(Icons.power_settings_new, size: 15),
                  label: const Text(
                    'STOP ALL',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            const Text(
              'Control Oven, Airfryer, Induction Hob, Sous-Vide, Smart Kettle & Range Hood via compact 8-byte BLE GATT binary commands (XOR-verified) and ESP32 relay/Wi-Fi sync.',
              style: TextStyle(
                fontSize: 12,
                color: MobColors.textSecondary,
                height: 1.35,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecentTxLog() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 10),
        const Text(
          'Recent BLE GATT Binary Command Frames (TX)',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w800,
            color: MobColors.textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: MobColors.card,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: MobColors.border),
          ),
          child: Column(
            children: state.recentBleCommands.take(6).map((frame) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    WirelessTinyPill(
                      label: frame.deliveredViaRealBle ? 'BLE HW' : 'GATT TX',
                      color: frame.deliveredViaRealBle
                          ? MobColors.green
                          : const Color(0xFF48DBFB),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            frame.summary,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: MobColors.textPrimary,
                            ),
                          ),
                          Text(
                            frame.hexString,
                            style: const TextStyle(
                              fontSize: 11,
                              fontFamily: 'monospace',
                              color: MobColors.gold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }
}
