import 'package:flutter/material.dart';

import '../../../../core/theme/mob_colors.dart';
import '../../domain/entities/smart_kitchen_device.dart';
import '../../providers/wireless_providers.dart';
import 'wireless_badges.dart';

class WifiCoOpTab extends StatelessWidget {
  const WifiCoOpTab({
    super.key,
    required this.state,
    required this.notifier,
    required this.peerIpController,
  });

  final SmartKitchenHubState state;
  final SmartKitchenHubNotifier notifier;
  final TextEditingController peerIpController;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLanServerCard(),
        const SizedBox(height: 16),
        _buildPeerSyncControlsCard(context),
        const SizedBox(height: 18),
        _buildPacketInspectorLog(),
      ],
    );
  }

  Widget _buildLanServerCard() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: MobColors.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: state.isLanHostRunning ? MobColors.green : MobColors.border,
          width: 1.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.wifi_tethering,
                color: state.isLanHostRunning ? MobColors.green : MobColors.primaryLight,
                size: 24,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Wi-Fi LAN Co-Op Server (Android ↔ iOS ↔ ESP32)',
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w900,
                        color: MobColors.textPrimary,
                      ),
                    ),
                    Text(
                      state.isLanHostRunning
                          ? 'Active Endpoint: http://${state.localIpAddress}:${state.lanPort} · Room: ${state.roomCode}'
                          : 'Connect phones and sensors on the same Wi-Fi or mobile hotspot.',
                      style: const TextStyle(fontSize: 12, color: MobColors.textSecondary),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: notifier.toggleLanCoOpServer,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: state.isLanHostRunning ? MobColors.red : MobColors.green,
                    foregroundColor: Colors.white,
                  ),
                  icon: Icon(
                    state.isLanHostRunning
                        ? Icons.stop_circle_outlined
                        : Icons.play_circle_outline,
                    size: 18,
                  ),
                  label: Text(
                    state.isLanHostRunning
                        ? 'Close Wireless Room'
                        : 'Start Wireless Co-Op Room',
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              SmallSpecBadge(
                label: state.isUdpDiscoveryActive
                    ? 'UDP Broadcast MANET (255.255.255.255:41234): ACTIVE'
                    : 'UDP Broadcast MANET (:41234): READY',
                color: state.isUdpDiscoveryActive ? MobColors.green : MobColors.gold,
              ),
              SmallSpecBadge(
                label: 'Connected Peers: ${state.connectedPeerCount}',
                color: MobColors.primaryLight,
              ),
              for (final peer in state.discoveredPeers)
                SmallSpecBadge(
                  label: 'Discovered Node: $peer',
                  color: MobColors.green,
                ),
              if (state.lastSyncedCookStep != null)
                SmallSpecBadge(
                  label: 'Cook Step: ${state.lastSyncedCookStep}',
                  color: MobColors.gold,
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPeerSyncControlsCard(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: MobColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: MobColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Connect to Companion Phone or Test Co-Op Sync',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: MobColors.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: peerIpController,
                  style: const TextStyle(color: MobColors.textPrimary, fontSize: 13.5),
                  decoration: const InputDecoration(
                    hintText: 'e.g., 192.168.1.55:8765',
                  ),
                ),
              ),
              const SizedBox(width: 10),
              ElevatedButton(
                onPressed: () => notifier.sendSyncPingToPeer(peerIpController.text),
                child: const Text('Handshake (Ping)'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () async {
                await notifier.simulatePeerShoppingSync();
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        '📲 Wireless Co-Op: Supermarket list updated from companion phone!',
                      ),
                      backgroundColor: MobColors.green,
                    ),
                  );
                }
              },
              icon: const Icon(Icons.sync, size: 18, color: MobColors.gold),
              label: const Text(
                'Simulate Peer Grocery Check (Live Sync)',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: MobColors.gold,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () async {
                await notifier.simulatePeerCookStepSync();
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        '👨‍🍳 Co-Op Cook Mode Sync: Peer step transition received over WebSocket!',
                      ),
                      backgroundColor: MobColors.primary,
                    ),
                  );
                }
              },
              icon: const Icon(
                Icons.soup_kitchen_outlined,
                size: 18,
                color: MobColors.primaryLight,
              ),
              label: const Text(
                'Simulate Peer Cook Mode Step Sync',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: MobColors.primaryLight,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPacketInspectorLog() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Live Wireless Packet & Protocol Log (Packet Inspector)',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w800,
            color: MobColors.textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        if (state.syncEvents.isEmpty)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: MobColors.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: MobColors.border),
            ),
            child: const Text(
              'No wireless packet traffic yet. Connect to a BLE device above or start a Wireless Co-Op room.',
              style: TextStyle(fontSize: 12.5, color: MobColors.textMuted),
            ),
          )
        else
          for (final evt in state.syncEvents.take(8))
            Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: MobColors.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: MobColors.border),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.swap_horiz, size: 16, color: MobColors.primaryLight),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          evt.senderDevice,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: MobColors.gold,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          evt.description,
                          style: const TextStyle(
                            fontSize: 12,
                            color: MobColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
      ],
    );
  }
}
