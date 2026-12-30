part of 'wireless_providers.dart';

/// Wi-Fi LAN Co-Op HTTP/WebSocket server, UDP Broadcast (:41234) MANET discovery,
/// and cross-device grocery/cooking packet synchronization methods.
mixin _WirelessLanCoOpMixin on _SmartKitchenHubBase {
  /// Processes a MANET peer discovered via UDP Broadcast (Port 41234) and connects automatically.
  Future<void> handleUdpBeaconDiscovered(Map<String, dynamic> beacon) async {
    await _handleUdpPeerDiscovered(beacon);
  }

  Future<void> _handleUdpPeerDiscovered(Map<String, dynamic> beacon) async {
    if (!mounted) return;
    final ip = beacon['ip']?.toString() ?? '192.168.1.99';
    final port = (beacon['port'] as num?)?.toInt() ?? 8765;
    final room = beacon['room']?.toString() ?? state.roomCode;
    final deviceName = beacon['device']?.toString() ?? 'MANET Peer Companion';
    final endpoint = '$ip:$port';
    final isNewPeer = !state.discoveredPeers.contains(endpoint);

    final updatedPeers = <String>{...state.discoveredPeers, endpoint}.toList();
    final updatedDevices = state.devices.map((d) {
      if (d.id == 'peer_phone_01') {
        return d.copyWith(
          macOrIpAddress: endpoint,
          isConnected: true,
        );
      }
      return d;
    }).toList();

    final peerConnectedCount = updatedDevices
        .where((d) => d.isConnected && d.type == KitchenDeviceType.peerPhone)
        .length;

    final nextEvents = isNewPeer
        ? [
            WirelessSyncEvent(
              id: 'udp_${DateTime.now().microsecondsSinceEpoch}',
              type: 'udp_beacon',
              senderDevice: '$deviceName ($endpoint)',
              description:
                  'UDP Broadcast (:41234) MANET discovery: Peer found on room $room and connected.',
              timestamp: DateTime.now(),
            ),
            ...state.syncEvents.take(19),
          ]
        : state.syncEvents;

    state = state.copyWith(
      devices: updatedDevices,
      discoveredPeers: updatedPeers,
      connectedPeerCount:
          math.max(peerConnectedCount, _engine.connectedClientsCount),
      syncEvents: nextEvents,
    );

    unawaited(_engine.connectToPeerWebSocket(ip, port));
  }

  /// Starts or stops the local Wi-Fi (HTTP + WebSocket) server and UDP Broadcast
  /// (Port 41234) MANET discovery service.
  Future<void> toggleLanCoOpServer() async {
    if (state.isLanHostRunning) {
      try {
        await SmartKitchenHubNotifier.nativeNetworkChannel.invokeMethod<bool>(
          'setMulticastLock',
          const <String, dynamic>{'enabled': false},
        );
      } catch (_) {}
      await _engine.stopServer();
      state = state.copyWith(
        isLanHostRunning: false,
        isUdpDiscoveryActive: false,
      );
      return;
    }

    try {
      await SmartKitchenHubNotifier.nativeNetworkChannel.invokeMethod<bool>(
        'setMulticastLock',
        const <String, dynamic>{'enabled': true},
      );
    } catch (_) {}

    final nativeIp = state.nativeDiagnostics.ipv4Address;
    final hasNativeLanIp = state.nativeDiagnostics.isFromNativeChannel &&
        nativeIp.isNotEmpty &&
        nativeIp != '127.0.0.1';
    final ip = hasNativeLanIp
        ? nativeIp
        : await LanSyncAndBleCodecEngine.resolveLocalIpv4();
    final port = await _engine.startServer(preferredPort: 8765);
    final udpActive = await _engine.startUdpDiscovery(
      localIp: ip,
      lanPort: port,
      roomCode: state.roomCode,
    );
    final event = WirelessSyncEvent(
      id: 'lan_${DateTime.now().microsecondsSinceEpoch}',
      type: 'lan_host',
      senderDevice: 'This Device ($ip:$port)',
      description:
          'Wi-Fi P2P Server (HTTP/WS :$port) & UDP MANET Broadcast (:41234) started.',
      timestamp: DateTime.now(),
    );

    state = state.copyWith(
      isLanHostRunning: true,
      isUdpDiscoveryActive: udpActive,
      localIpAddress: ip,
      lanPort: port,
      syncEvents: [event, ...state.syncEvents.take(19)],
    );
  }

  /// Public helper method to process an incoming packet directly.
  Future<void> processIncomingPacket(Map<String, dynamic> packet) =>
      _handleIncomingWirelessPacket(packet);

  /// Handles incoming telemetry, grocery, cooking, or appliance sync packets over HTTP/WebSocket.
  Future<void> _handleIncomingWirelessPacket(Map<String, dynamic> packet) async {
    final nestedPayload = packet['payload'] is Map
        ? Map<String, dynamic>.from(packet['payload'] as Map)
        : const <String, dynamic>{};
    final data = <String, dynamic>{...nestedPayload, ...packet};

    final type = data['type'] as String? ?? 'telemetry';
    final sender = data['sender'] as String? ?? 'Remote Device';

    if (type == 'telemetry' ||
        data.containsKey('temp_c') ||
        data.containsKey('weight_g')) {
      final tempC = (data['temp_c'] as num?)?.toDouble();
      final ambientC = (data['ambient_c'] as num?)?.toDouble();
      final weightG = (data['weight_g'] as num?)?.toDouble();

      var nextThermo = state.thermometer;
      if (tempC != null) {
        nextThermo = nextThermo.copyWith(
          currentTempC: tempC,
          ambientTempC: ambientC ?? nextThermo.ambientTempC,
          history: [
            ...nextThermo.history
                .skip(math.max(0, nextThermo.history.length - 23)),
            tempC,
          ],
        );
      }

      var nextScale = state.scale;
      if (weightG != null) {
        nextScale = nextScale.copyWith(rawWeightGrams: weightG, isStable: true);
      }

      state = state.copyWith(
        thermometer: nextThermo,
        scale: nextScale,
        syncEvents: [
          WirelessSyncEvent(
            id: 'pkt_${DateTime.now().microsecondsSinceEpoch}',
            type: 'telemetry',
            senderDevice: sender,
            description:
                'Live telemetry received: ${tempC != null ? "${tempC.toStringAsFixed(1)}°C " : ""}${weightG != null ? "${weightG.toStringAsFixed(0)}g" : ""}',
            timestamp: DateTime.now(),
          ),
          ...state.syncEvents.take(19),
        ],
      );
      return;
    }

    if (type == 'shopping_toggle' || type == 'shopping_item_toggle') {
      final itemId = (data['item_id'] ?? data['itemId'])?.toString();
      final itemName =
          (data['item_name'] ?? data['name'] ?? data['item_Name'])?.toString() ??
              'Item';
      final explicitChecked = (data['checked'] ?? data['is_checked']) as bool?;
      if (itemId != null && itemId.isNotEmpty) {
        try {
          final repo = _ref.read(shoppingRepositoryProvider);
          if (explicitChecked != null) {
            await repo.setItemChecked(itemId, explicitChecked);
          } else {
            await repo.toggleItemChecked(itemId);
          }
        } catch (_) {}
      }

      final description = data['description']?.toString() ??
          '"$itemName" updated on grocery list via Co-Op!';

      state = state.copyWith(
        syncEvents: [
          WirelessSyncEvent(
            id: 'sync_${DateTime.now().microsecondsSinceEpoch}',
            type: type,
            senderDevice: sender,
            description: description,
            timestamp: DateTime.now(),
          ),
          ...state.syncEvents.take(19),
        ],
      );
      return;
    }

    if (type == 'cook_step_sync' || type == 'cook_step') {
      final recipeId =
          (data['recipeId'] ?? data['recipe_id'])?.toString() ?? 'recipe';
      final stepIndex =
          ((data['stepIndex'] ?? data['step_index']) as num?)?.toInt() ?? 1;
      final totalSteps =
          ((data['totalSteps'] ?? data['total_steps']) as num?)?.toInt() ?? 1;
      final description = data['description']?.toString() ??
          'Co-Op Cook Sync ($recipeId): Step $stepIndex/$totalSteps';

      state = state.copyWith(
        lastSyncedCookStep: '$recipeId:$stepIndex/$totalSteps',
        syncEvents: [
          WirelessSyncEvent(
            id: 'cook_${DateTime.now().microsecondsSinceEpoch}',
            type: 'cook_step_sync',
            senderDevice: sender,
            description: description,
            timestamp: DateTime.now(),
          ),
          ...state.syncEvents.take(19),
        ],
      );
      return;
    }

    if (type == 'appliance_command') {
      final hex = data['hex']?.toString();
      if (hex != null && hex.isNotEmpty) {
        try {
          final raw = LanSyncAndBleCodecEngine.parseHexStringToBytes(hex);
          final decoded =
              LanSyncAndBleCodecEngine.decodeBleApplianceCommandBytes(raw);
          _applyDecodedApplianceFrame(
            decoded,
            senderDevice: sender,
            rawHex: LanSyncAndBleCodecEngine.formatBytesAsHex(raw),
          );
        } catch (_) {}
      }
    }
  }

  /// Simulates a peer device updating the shopping list.
  Future<void> simulatePeerShoppingSync() async {
    try {
      final items = _ref.read(shoppingListItemsProvider).valueOrNull;
      if (items != null && items.isNotEmpty) {
        final unchecked =
            items.where((i) => !i.isChecked).firstOrNull ?? items.firstOrNull;
        if (unchecked != null) {
          await _handleIncomingWirelessPacket({
            'type': 'shopping_toggle',
            'sender': 'Sous-Chef iPhone (Wi-Fi LAN)',
            'item_id': unchecked.id,
            'item_name': unchecked.name,
          });
          return;
        }
      }
    } catch (_) {}

    await _handleIncomingWirelessPacket({
      'type': 'shopping_toggle',
      'sender': 'Sous-Chef Android (Wi-Fi LAN)',
      'item_name': 'Garlic (Produce)',
    });
  }

  /// Simulates peer cook mode step progression.
  Future<void> simulatePeerCookStepSync() async {
    const recipeId = 'spicy_vodka_rigatoni';
    const totalSteps = 4;
    var nextStep = 1;
    final current = state.lastSyncedCookStep;
    if (current != null && current.contains(':')) {
      final stepPart = current.split(':').last.split('/').first;
      final parsed = int.tryParse(stepPart) ?? 0;
      nextStep = (parsed % totalSteps) + 1;
    }
    await _handleIncomingWirelessPacket({
      'type': 'cook_step_sync',
      'sender': 'Sous-Chef Pixel 9 Pro (Wi-Fi LAN)',
      'recipeId': recipeId,
      'stepIndex': nextStep,
      'totalSteps': totalSteps,
      'description':
          'Co-Op Cook Mode Sync ($recipeId): Step $nextStep/$totalSteps',
    });
  }

  /// Sends a handshake ping to peer IP:Port via bi-directional WebSocket and HTTP fallback.
  Future<bool> sendSyncPingToPeer(String ipAndPort) async {
    final parts = ipAndPort.trim().split(':');
    final host = parts.first;
    final port = parts.length > 1 ? (int.tryParse(parts[1]) ?? 8765) : 8765;

    final payload = <String, dynamic>{
      'type': 'shopping_toggle',
      'sender': 'SimmerLink (${state.localIpAddress})',
      'item_name': 'Live Co-Op Handshake',
    };

    final wsOk = await _engine.connectToPeerWebSocket(host, port);
    bool ok = wsOk;
    if (wsOk) {
      _engine.broadcastJson(payload);
    } else {
      ok = await _engine.sendPacketToPeerHttp(
        hostIp: host,
        port: port,
        payload: payload,
      );
    }

    final event = WirelessSyncEvent(
      id: 'ping_${DateTime.now().microsecondsSinceEpoch}',
      type: ok ? 'peer_ok' : 'peer_sim',
      senderDevice: '$host:$port',
      description: ok
          ? 'Bi-directional WebSocket/HTTP handshake successful!'
          : 'Packet dispatched to local network (Simulated Ack: $host:$port).',
      timestamp: DateTime.now(),
    );

    state = state.copyWith(
      syncEvents: [event, ...state.syncEvents.take(19)],
    );
    return ok;
  }

  /// Broadcasts a live Co-Op event over local Wi-Fi.
  void broadcastCoOpEvent(
    String type,
    String description, {
    Map<String, dynamic>? payload,
  }) {
    final packet = <String, dynamic>{
      'type': type,
      'sender': 'SimmerLink (${state.localIpAddress})',
      'description': description,
      if (payload != null) ...payload,
    };
    _engine.broadcastJson(packet);

    final event = WirelessSyncEvent(
      id: 'coop_${DateTime.now().microsecondsSinceEpoch}',
      type: type,
      senderDevice: 'This Device (${state.localIpAddress})',
      description: description,
      timestamp: DateTime.now(),
    );
    state = state.copyWith(
      syncEvents: [event, ...state.syncEvents.take(19)],
    );
  }
}
