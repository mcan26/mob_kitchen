part of 'wireless_providers.dart';

/// Native BLE 5.0 GATT hardware bridge (Android BluetoothLeScanner / iOS CoreBluetooth)
/// and universal 8-byte XOR-verified smart kitchen appliance control (GATT 0xFFE0 -> 0xFF01).
mixin _WirelessBleAppliancesMixin on _SmartKitchenHubBase {
  void _listenToNativeBleEvents() {
    try {
      _bleEventSubscription = SmartKitchenHubNotifier.nativeBleEventChannel
          .receiveBroadcastStream()
          .listen(
        (dynamic raw) {
          if (raw is Map) {
            handleNativeBleEvent(Map<String, dynamic>.from(raw));
          }
        },
        onError: (_) {},
      );
    } catch (_) {
      // Headless unit/widget test environments without platform channels.
    }
  }

  /// Processes real Android/iOS native BLE events (scan_result, connection_state,
  /// services_discovered, characteristic_value, scan_stopped, ble_error).
  void handleNativeBleEvent(Map<String, dynamic> event) {
    if (!mounted) return;
    final eventType = event['event']?.toString() ?? '';

    switch (eventType) {
      case 'scan_result':
        _handleBleScanResult(event);
      case 'scan_stopped':
        state = state.copyWith(
          isRealBleScanning: false,
          bleStatusMessage: state.realBlePeripherals.isEmpty
              ? 'Scan finished · No physical BLE peripherals found nearby'
              : 'Scan complete · ${state.realBlePeripherals.length} physical BLE device(s) found',
        );
      case 'connection_state':
        _handleBleConnectionState(event);
      case 'services_discovered':
        _handleBleServicesDiscovered(event);
      case 'characteristic_value':
        _handleBleCharacteristicValue(event);
      case 'ble_error':
        final msg = event['message']?.toString() ?? 'Unknown BLE error';
        state = state.copyWith(
          isRealBleScanning: false,
          bleStatusMessage: 'BLE Notice: $msg',
        );
    }
  }

  void _handleBleScanResult(Map<String, dynamic> event) {
    final id = event['deviceId']?.toString() ?? '';
    if (id.isEmpty) return;
    final name = event['name']?.toString() ?? 'BLE Device ($id)';
    final rssi = (event['rssi'] as num?)?.toInt() ?? -65;
    final rawUuids = event['serviceUuids'];
    final serviceUuids = rawUuids is List
        ? rawUuids.map((e) => e.toString().toLowerCase()).toList()
        : <String>[];

    final existingIndex =
        state.realBlePeripherals.indexWhere((p) => p.id == id);
    if (existingIndex >= 0) {
      final existing = state.realBlePeripherals[existingIndex];
      final mergedUuids =
          <String>{...existing.serviceUuids, ...serviceUuids}.toList();
      final resolvedName =
          name.startsWith('BLE Device') && !existing.name.startsWith('BLE Device')
              ? existing.name
              : name;
      // Avoid needless UI rebuilds on tiny ±2 dBm RSSI noise during active BLE scan.
      if (resolvedName == existing.name &&
          mergedUuids.length == existing.serviceUuids.length &&
          (rssi - existing.rssiDbm).abs() < 3) {
        return;
      }
      final nextList = [...state.realBlePeripherals];
      nextList[existingIndex] = existing.copyWith(
        name: resolvedName,
        rssiDbm: rssi,
        serviceUuids: mergedUuids,
      );
      nextList.sort((a, b) => b.rssiDbm.compareTo(a.rssiDbm));
      state = state.copyWith(
        realBlePeripherals: nextList,
        bleStatusMessage:
            'BLE scan active · ${nextList.length} hardware device(s) nearby',
      );
      return;
    }

    if (state.realBlePeripherals.length >= 25) return;

    final nextList = [
      ...state.realBlePeripherals,
      DiscoveredBlePeripheral(
        id: id,
        name: name,
        rssiDbm: rssi,
        serviceUuids: serviceUuids,
      ),
    ]..sort((a, b) => b.rssiDbm.compareTo(a.rssiDbm));
    state = state.copyWith(
      realBlePeripherals: nextList,
      bleStatusMessage:
          'BLE scan active · ${nextList.length} hardware device(s) nearby',
    );
  }

  void _handleBleConnectionState(Map<String, dynamic> event) {
    final id = event['deviceId']?.toString() ?? '';
    final connected = event['connected'] as bool? ?? false;
    final nextList = state.realBlePeripherals.map((p) {
      return p.id == id ? p.copyWith(isConnected: connected) : p;
    }).toList();
    final matched = nextList.where((p) => p.id == id).firstOrNull;
    final nextAppliances = state.appliances.map((a) {
      if (a.boundBleDeviceId == id) {
        return a.copyWith(isConnected: connected, isSimulated: !connected);
      }
      return a;
    }).toList();

    state = state.copyWith(
      realBlePeripherals: nextList,
      appliances: nextAppliances,
      bleStatusMessage: connected
          ? 'Connected to physical BLE GATT: ${matched?.name ?? id}'
          : 'Disconnected from BLE device: ${matched?.name ?? id}',
      syncEvents: [
        WirelessSyncEvent(
          id: 'ble_conn_${DateTime.now().microsecondsSinceEpoch}',
          type: connected ? 'ble_connect' : 'ble_disconnect',
          senderDevice: matched?.name ?? id,
          description: connected
              ? 'Real BLE 5.0 GATT connection established ($id).'
              : 'Real BLE 5.0 GATT link closed ($id).',
          timestamp: DateTime.now(),
        ),
        ...state.syncEvents.take(19),
      ],
    );
  }

  void _handleBleServicesDiscovered(Map<String, dynamic> event) {
    final id = event['deviceId']?.toString() ?? '';
    final serviceUuids = (event['serviceUuids'] as List?)
            ?.map((e) => e.toString().toLowerCase())
            .toList() ??
        const <String>[];
    final writableChars = (event['writableCharacteristics'] as List?)
            ?.map((e) => e.toString().toLowerCase())
            .toList() ??
        const <String>[];

    final nextList = state.realBlePeripherals.map((p) {
      if (p.id == id) {
        return p.copyWith(
          isConnected: true,
          serviceUuids: <String>{...p.serviceUuids, ...serviceUuids}.toList(),
          writableCharacteristics: writableChars,
        );
      }
      return p;
    }).toList();

    state = state.copyWith(
      realBlePeripherals: nextList,
      bleStatusMessage:
          'GATT services ready (${serviceUuids.length} services, ${writableChars.length} writable)',
      syncEvents: [
        WirelessSyncEvent(
          id: 'ble_srv_${DateTime.now().microsecondsSinceEpoch}',
          type: 'ble_gatt',
          senderDevice: id,
          description:
              'Discovered ${serviceUuids.length} GATT services & ${writableChars.length} writable characteristics.',
          timestamp: DateTime.now(),
        ),
        ...state.syncEvents.take(19),
      ],
    );
  }

  void _handleBleCharacteristicValue(Map<String, dynamic> event) {
    final charUuid = (event['characteristicUuid']?.toString() ?? '').toLowerCase();
    final deviceId = event['deviceId']?.toString() ?? 'BLE Peripheral';
    final rawBytes = (event['bytes'] as List?)
            ?.map((e) => (e as num).toInt() & 0xFF)
            .toList() ??
        const <int>[];
    if (rawBytes.isEmpty) return;

    if (charUuid.contains('2a6e') && rawBytes.length >= 2) {
      try {
        final tempC = LanSyncAndBleCodecEngine.decodeBleTemperatureBytes(rawBytes);
        final nextHistory = [
          ...state.thermometer.history
              .skip(math.max(0, state.thermometer.history.length - 23)),
          tempC,
        ];
        state = state.copyWith(
          thermometer: state.thermometer.copyWith(
            currentTempC: tempC,
            history: nextHistory,
          ),
        );
      } catch (_) {}
      return;
    }

    if (charUuid.contains('2a9d') && rawBytes.length >= 3) {
      try {
        final weightG = LanSyncAndBleCodecEngine.decodeBleScaleWeightBytes(rawBytes);
        state = state.copyWith(
          scale: state.scale.copyWith(
            rawWeightGrams: weightG,
            isStable: true,
          ),
        );
      } catch (_) {}
      return;
    }

    if (charUuid.contains('ff02') && rawBytes.length >= 8) {
      try {
        final decoded =
            LanSyncAndBleCodecEngine.decodeBleApplianceCommandBytes(rawBytes);
        _applyDecodedApplianceFrame(
          decoded,
          senderDevice: 'BLE $deviceId',
          rawHex: LanSyncAndBleCodecEngine.formatBytesAsHex(rawBytes),
        );
      } catch (_) {}
    }
  }

  /// Starts a real physical Bluetooth Low Energy (BLE 5.0) scan on Android/iOS.
  Future<bool> startRealBleScan({int timeoutMs = 8000}) async {
    if (state.isRealBleScanning) return true;
    state = state.copyWith(
      isRealBleScanning: true,
      bleStatusMessage: 'Scanning nearby Bluetooth Low Energy hardware...',
    );

    try {
      final resp = await SmartKitchenHubNotifier.nativeBleChannel
          .invokeMapMethod<String, dynamic>(
        'startScan',
        <String, dynamic>{'timeoutMs': timeoutMs},
      );
      final started = resp?['started'] as bool? ?? false;
      final status = resp?['status']?.toString() ?? 'UNKNOWN';
      if (!mounted) return started;
      if (!started) {
        final friendly = switch (status) {
          'BLUETOOTH_OFF' =>
            'Bluetooth is OFF — enable Bluetooth in device settings.',
          'PERMISSION_DENIED' =>
            'Bluetooth permission denied — allow Nearby Devices in settings.',
          'UNAVAILABLE' => 'No BLE radio adapter detected on this device.',
          'INITIALIZING' =>
            'Bluetooth radio initializing — tap Scan again in 1s.',
          _ => 'Real BLE scan unavailable ($status). Simulator mode active.',
        };
        state = state.copyWith(
          isRealBleScanning: false,
          bleStatusMessage: friendly,
        );
      }
      return started;
    } catch (_) {
      if (mounted) {
        state = state.copyWith(
          isRealBleScanning: false,
          bleStatusMessage:
              'Native BLE hardware channel unavailable (Simulator mode active).',
        );
      }
      return false;
    }
  }

  Future<void> stopRealBleScan() async {
    try {
      await SmartKitchenHubNotifier.nativeBleChannel.invokeMethod<bool>('stopScan');
    } catch (_) {}
    if (mounted) {
      state = state.copyWith(
        isRealBleScanning: false,
        bleStatusMessage: 'BLE scan stopped.',
      );
    }
  }

  Future<bool> toggleRealBlePeripheralConnection(String peripheralId) async {
    final target =
        state.realBlePeripherals.where((p) => p.id == peripheralId).firstOrNull;
    if (target == null) return false;
    try {
      if (target.isConnected) {
        await SmartKitchenHubNotifier.nativeBleChannel.invokeMethod<bool>(
          'disconnectDevice',
          <String, dynamic>{'deviceId': peripheralId},
        );
        handleNativeBleEvent(<String, dynamic>{
          'event': 'connection_state',
          'deviceId': peripheralId,
          'connected': false,
        });
        return true;
      } else {
        final ok = await SmartKitchenHubNotifier.nativeBleChannel
                .invokeMethod<bool>(
              'connectDevice',
              <String, dynamic>{'deviceId': peripheralId},
            ) ??
            false;
        return ok;
      }
    } catch (_) {
      return false;
    }
  }

  /// Binds a real discovered BLE peripheral (e.g. ESP32 or smart appliance) to an
  /// appliance control card so all commands write directly over BLE GATT.
  void bindRealBlePeripheralToAppliance({
    required String peripheralId,
    required String applianceId,
  }) {
    final peripheral =
        state.realBlePeripherals.where((p) => p.id == peripheralId).firstOrNull;
    if (peripheral == null) return;

    var serviceUuid = LanSyncAndBleCodecEngine.bleKitchenControlServiceUuid;
    var charUuid = LanSyncAndBleCodecEngine.bleKitchenControlWriteCharUuid;
    final matchingKitchenChar = peripheral.writableCharacteristics
        .where((c) => c.contains('ff01'))
        .firstOrNull;
    final chosenPair =
        matchingKitchenChar ?? peripheral.writableCharacteristics.firstOrNull;
    if (chosenPair != null && chosenPair.contains('|')) {
      final parts = chosenPair.split('|');
      serviceUuid = parts[0];
      charUuid = parts[1];
    }

    final nextPeripherals = state.realBlePeripherals.map((p) {
      if (p.id == peripheralId) {
        return p.copyWith(boundApplianceId: applianceId);
      }
      if (p.boundApplianceId == applianceId) {
        return p.copyWith(clearBoundApplianceId: true);
      }
      return p;
    }).toList();

    final nextAppliances = state.appliances.map((a) {
      if (a.id == applianceId) {
        return a.copyWith(
          macAddress: peripheral.id,
          gattServiceUuid: serviceUuid,
          gattWriteCharUuid: charUuid,
          boundBleDeviceId: peripheral.id,
          isConnected: peripheral.isConnected,
          isSimulated: !peripheral.isConnected,
          rssiDbm: peripheral.rssiDbm,
        );
      }
      return a;
    }).toList();

    state = state.copyWith(
      realBlePeripherals: nextPeripherals,
      appliances: nextAppliances,
      syncEvents: [
        WirelessSyncEvent(
          id: 'bind_${DateTime.now().microsecondsSinceEpoch}',
          type: 'ble_bind',
          senderDevice: peripheral.name,
          description:
              'Bound BLE peripheral (${peripheral.id}) to appliance $applianceId (GATT write ready).',
          timestamp: DateTime.now(),
        ),
        ...state.syncEvents.take(19),
      ],
    );
  }

  /// Dispatches an arbitrary raw HEX payload to any writable GATT characteristic
  /// on a connected physical BLE peripheral.
  Future<bool> sendRawBleGattHex({
    required String peripheralId,
    required String serviceUuid,
    required String characteristicUuid,
    required String hexPayload,
  }) async {
    final bytes = LanSyncAndBleCodecEngine.parseHexStringToBytes(hexPayload);
    final hexFormatted = LanSyncAndBleCodecEngine.formatBytesAsHex(bytes);
    bool written = false;
    try {
      written = await SmartKitchenHubNotifier.nativeBleChannel.invokeMethod<bool>(
            'writeCharacteristic',
            <String, dynamic>{
              'deviceId': peripheralId,
              'serviceUuid': serviceUuid,
              'characteristicUuid': characteristicUuid,
              'bytes': bytes.toList(),
              'withoutResponse': false,
            },
          ) ??
          false;
    } catch (_) {
      written = false;
    }

    final frame = BleCommandFrame(
      id: 'raw_${DateTime.now().microsecondsSinceEpoch}',
      targetDeviceId: peripheralId,
      targetName: 'Raw GATT ($peripheralId)',
      applianceCode: bytes.length > 1 ? bytes[1] : 0x00,
      opcode: bytes.length > 2 ? bytes[2] : 0x00,
      rawBytes: bytes.toList(),
      hexString: hexFormatted,
      deliveredViaRealBle: written,
      summary: written
          ? 'Raw BLE GATT WRITE sent [$hexFormatted] -> $characteristicUuid'
          : 'Raw BLE GATT WRITE queued/failed [$hexFormatted]',
      timestamp: DateTime.now(),
    );

    state = state.copyWith(
      recentBleCommands: [frame, ...state.recentBleCommands.take(19)],
      syncEvents: [
        WirelessSyncEvent(
          id: frame.id,
          type: 'ble_write',
          senderDevice: peripheralId,
          description: frame.summary,
          timestamp: frame.timestamp,
        ),
        ...state.syncEvents.take(19),
      ],
    );
    return written;
  }

  Future<BleCommandFrame> _dispatchApplianceCommand({
    required SmartKitchenAppliance appliance,
    required BleCommandOpcode opcode,
    required int flagByte,
    required int valueU16,
    int auxByte = 0,
    required String summary,
  }) async {
    final bytes = LanSyncAndBleCodecEngine.encodeBleApplianceCommandBytes(
      applianceCode: appliance.type.code,
      opcode: opcode.code,
      flagByte: flagByte,
      valueU16: valueU16,
      auxByte: auxByte,
    );
    final hex = LanSyncAndBleCodecEngine.formatBytesAsHex(bytes);

    final targetPeripheral = appliance.boundBleDeviceId != null
        ? state.realBlePeripherals
            .where((p) => p.id == appliance.boundBleDeviceId && p.isConnected)
            .firstOrNull
        : state.realBlePeripherals
            .where((p) => p.isConnected && p.supportsKitchenControl)
            .firstOrNull;

    var deliveredViaRealBle = false;
    if (targetPeripheral != null) {
      try {
        deliveredViaRealBle = await SmartKitchenHubNotifier.nativeBleChannel
                .invokeMethod<bool>(
              'writeCharacteristic',
              <String, dynamic>{
                'deviceId': targetPeripheral.id,
                'serviceUuid': appliance.gattServiceUuid,
                'characteristicUuid': appliance.gattWriteCharUuid,
                'bytes': bytes.toList(),
                'withoutResponse': false,
              },
            ) ??
            false;
      } catch (_) {
        deliveredViaRealBle = false;
      }
    }

    if (_engine.isRunning || _engine.connectedClientsCount > 0) {
      _engine.broadcastJson(<String, dynamic>{
        'type': 'appliance_command',
        'sender': 'SimmerLink (${state.localIpAddress})',
        'appliance_id': appliance.id,
        'appliance_code': appliance.type.code,
        'opcode': opcode.code,
        'hex': hex,
        'description': summary,
      });
    }

    final frame = BleCommandFrame(
      id: 'cmd_${DateTime.now().microsecondsSinceEpoch}',
      targetDeviceId: targetPeripheral?.id ?? appliance.id,
      targetName: appliance.name,
      applianceCode: appliance.type.code,
      opcode: opcode.code,
      rawBytes: bytes.toList(),
      hexString: hex,
      deliveredViaRealBle: deliveredViaRealBle,
      summary: summary,
      timestamp: DateTime.now(),
    );

    if (mounted) {
      final updatedAppliances = state.appliances.map((a) {
        return a.id == appliance.id ? a.copyWith(lastCommandHex: hex) : a;
      }).toList();
      state = state.copyWith(
        appliances: updatedAppliances,
        recentBleCommands: [frame, ...state.recentBleCommands.take(19)],
        syncEvents: [
          WirelessSyncEvent(
            id: frame.id,
            type: deliveredViaRealBle ? 'ble_write_hw' : 'ble_write_sim',
            senderDevice: appliance.name,
            description:
                '$summary · [${deliveredViaRealBle ? "BLE HW" : "BLE GATT"}: $hex]',
            timestamp: frame.timestamp,
          ),
          ...state.syncEvents.take(19),
        ],
      );
    }
    return frame;
  }

  @override
  void _applyDecodedApplianceFrame(
    Map<String, int> decoded, {
    required String senderDevice,
    required String rawHex,
  }) {
    final code = decoded['applianceCode'] ?? 0;
    final opcode = decoded['opcode'] ?? 0;
    final flag = decoded['flagByte'] ?? 0;
    final valueU16 = decoded['valueU16'] ?? 0;
    final auxByte = decoded['auxByte'] ?? 0;

    if (opcode == BleCommandOpcode.emergencyStopAll.code) {
      state = state.copyWith(
        appliances: state.appliances
            .map(
              (a) => a.copyWith(
                isPoweredOn: false,
                remainingSeconds: 0,
                lastCommandHex: rawHex,
              ),
            )
            .toList(),
        syncEvents: [
          WirelessSyncEvent(
            id: 'estop_${DateTime.now().microsecondsSinceEpoch}',
            type: 'appliance_estop',
            senderDevice: senderDevice,
            description:
                'Remote Emergency Stop received ($rawHex) — all appliances OFF.',
            timestamp: DateTime.now(),
          ),
          ...state.syncEvents.take(19),
        ],
      );
      _ensureTelemetryLoop();
      return;
    }

    final updated = state.appliances.map((a) {
      if (a.type.code != code) return a;
      return switch (opcode) {
        0x01 => a.copyWith(
            isConnected: true,
            isPoweredOn: flag == 1,
            remainingSeconds: flag == 1 ? a.timerMinutes * 60 : 0,
            lastCommandHex: rawHex,
          ),
        0x02 => a.copyWith(
            isConnected: true,
            targetTempC: (valueU16 / 10.0).clamp(
              a.type.minTempC,
              a.type.maxTempC > 0 ? a.type.maxTempC : 250.0,
            ),
            lastCommandHex: rawHex,
          ),
        0x03 => a.copyWith(
            isConnected: true,
            timerMinutes: valueU16.clamp(0, a.type.maxTimerMinutes),
            remainingSeconds: a.isPoweredOn ? valueU16 * 60 : 0,
            lastCommandHex: rawHex,
          ),
        0x04 => a.copyWith(
            isConnected: true,
            activeMode:
                flag < a.type.modes.length ? a.type.modes[flag] : a.activeMode,
            powerLevel: auxByte > 0 ? auxByte : a.powerLevel,
            lastCommandHex: rawHex,
          ),
        0x05 => a.copyWith(
            isConnected: true,
            auxEnabled: flag == 1,
            lastCommandHex: rawHex,
          ),
        _ => a.copyWith(lastCommandHex: rawHex),
      };
    }).toList();

    state = state.copyWith(
      appliances: updated,
      syncEvents: [
        WirelessSyncEvent(
          id: 'app_rx_${DateTime.now().microsecondsSinceEpoch}',
          type: 'appliance_status',
          senderDevice: senderDevice,
          description: 'BLE/LAN Appliance state synced [$rawHex].',
          timestamp: DateTime.now(),
        ),
        ...state.syncEvents.take(19),
      ],
    );
    _ensureTelemetryLoop();
  }

  /// Connects or disconnects a controllable smart kitchen appliance.
  void toggleApplianceConnection(String applianceId) {
    final target =
        state.appliances.where((a) => a.id == applianceId).firstOrNull;
    if (target == null) return;
    final nextConnected = !target.isConnected;
    final updated = state.appliances.map((a) {
      if (a.id != applianceId) return a;
      return a.copyWith(
        isConnected: nextConnected,
        isPoweredOn: nextConnected ? a.isPoweredOn : false,
        remainingSeconds: nextConnected ? a.remainingSeconds : 0,
      );
    }).toList();

    state = state.copyWith(
      appliances: updated,
      syncEvents: [
        WirelessSyncEvent(
          id: 'app_conn_${DateTime.now().microsecondsSinceEpoch}',
          type: nextConnected ? 'connect' : 'disconnect',
          senderDevice: target.name,
          description: nextConnected
              ? 'Paired ${target.name} over BLE GATT 0xFFE0 (${target.macAddress}).'
              : 'Disconnected ${target.name}.',
          timestamp: DateTime.now(),
        ),
        ...state.syncEvents.take(19),
      ],
    );
    _ensureTelemetryLoop();
  }

  /// Turns a smart kitchen appliance ON or OFF and writes an 8-byte BLE GATT command frame.
  Future<BleCommandFrame?> setAppliancePower(
    String applianceId,
    bool poweredOn,
  ) async {
    final target =
        state.appliances.where((a) => a.id == applianceId).firstOrNull;
    if (target == null) return null;

    final updated = state.appliances.map((a) {
      if (a.id != applianceId) return a;
      return a.copyWith(
        isConnected: true,
        isPoweredOn: poweredOn,
        remainingSeconds:
            poweredOn && a.timerMinutes > 0 ? a.timerMinutes * 60 : 0,
      );
    }).toList();
    state = state.copyWith(appliances: updated);
    _ensureTelemetryLoop();

    try {
      HapticFeedback.mediumImpact();
    } catch (_) {}

    return _dispatchApplianceCommand(
      appliance: updated.firstWhere((a) => a.id == applianceId),
      opcode: BleCommandOpcode.power,
      flagByte: poweredOn ? 1 : 0,
      valueU16: target.type.supportsTemperature
          ? (target.targetTempC * 10).round()
          : 0,
      auxByte: target.powerLevel,
      summary: '${target.name} turned ${poweredOn ? "ON" : "OFF"}',
    );
  }

  /// Sets the target temperature of a smart oven, airfryer, hob, sous-vide, or kettle.
  Future<BleCommandFrame?> setApplianceTargetTemp(
    String applianceId,
    double targetTempC,
  ) async {
    final target =
        state.appliances.where((a) => a.id == applianceId).firstOrNull;
    if (target == null || !target.type.supportsTemperature) return null;

    final clamped = double.parse(
      targetTempC
          .clamp(target.type.minTempC, target.type.maxTempC)
          .toStringAsFixed(1),
    );
    final updated = state.appliances.map((a) {
      if (a.id != applianceId) return a;
      return a.copyWith(isConnected: true, targetTempC: clamped);
    }).toList();
    state = state.copyWith(appliances: updated);

    return _dispatchApplianceCommand(
      appliance: updated.firstWhere((a) => a.id == applianceId),
      opcode: BleCommandOpcode.setTemp,
      flagByte: target.isPoweredOn ? 1 : 0,
      valueU16: (clamped * 10).round(),
      auxByte: target.powerLevel,
      summary:
          '${target.name} target set to ${clamped.toStringAsFixed(target.type.tempStepC < 1 ? 1 : 0)}°C',
    );
  }

  /// Sets the cooking/auto-shutoff timer in minutes for an appliance.
  Future<BleCommandFrame?> setApplianceTimer(
    String applianceId,
    int minutes,
  ) async {
    final target =
        state.appliances.where((a) => a.id == applianceId).firstOrNull;
    if (target == null) return null;

    final clamped = minutes.clamp(0, target.type.maxTimerMinutes);
    final updated = state.appliances.map((a) {
      if (a.id != applianceId) return a;
      return a.copyWith(
        isConnected: true,
        timerMinutes: clamped,
        remainingSeconds: a.isPoweredOn ? clamped * 60 : 0,
      );
    }).toList();
    state = state.copyWith(appliances: updated);

    return _dispatchApplianceCommand(
      appliance: updated.firstWhere((a) => a.id == applianceId),
      opcode: BleCommandOpcode.setTimer,
      flagByte: target.isPoweredOn ? 1 : 0,
      valueU16: clamped,
      summary: '${target.name} timer set to $clamped min',
    );
  }

  /// Sets the cooking mode (e.g. Convection, Air Fry, Pour-Over 92°C, Turbo).
  Future<BleCommandFrame?> setApplianceMode(
    String applianceId,
    String mode,
  ) async {
    final target =
        state.appliances.where((a) => a.id == applianceId).firstOrNull;
    if (target == null) return null;

    final modeIndex = math.max(0, target.type.modes.indexOf(mode));
    var adjustedTemp = target.targetTempC;
    if (target.type == SmartApplianceType.smartKettle) {
      if (mode.contains('100')) adjustedTemp = 100.0;
      if (mode.contains('92')) adjustedTemp = 92.0;
      if (mode.contains('80')) adjustedTemp = 80.0;
      if (mode.contains('60')) adjustedTemp = 60.0;
    } else if (target.type == SmartApplianceType.sousVide) {
      if (mode.contains('56')) adjustedTemp = 56.0;
      if (mode.contains('65')) adjustedTemp = 65.0;
    }

    final updated = state.appliances.map((a) {
      if (a.id != applianceId) return a;
      return a.copyWith(
        isConnected: true,
        activeMode: mode,
        targetTempC: adjustedTemp,
      );
    }).toList();
    state = state.copyWith(appliances: updated);

    return _dispatchApplianceCommand(
      appliance: updated.firstWhere((a) => a.id == applianceId),
      opcode: BleCommandOpcode.setModeOrLevel,
      flagByte: modeIndex,
      valueU16:
          target.type.supportsTemperature ? (adjustedTemp * 10).round() : 0,
      auxByte: target.powerLevel,
      summary: '${target.name} mode -> $mode',
    );
  }

  /// Sets power/fan level (1..9 for Induction Hob, 1..4 for Range Hood).
  Future<BleCommandFrame?> setAppliancePowerLevel(
    String applianceId,
    int level,
  ) async {
    final target =
        state.appliances.where((a) => a.id == applianceId).firstOrNull;
    if (target == null || !target.type.supportsPowerLevel) return null;

    final clamped = level.clamp(1, target.type.maxPowerLevel);
    final updated = state.appliances.map((a) {
      if (a.id != applianceId) return a;
      return a.copyWith(isConnected: true, powerLevel: clamped);
    }).toList();
    state = state.copyWith(appliances: updated);

    return _dispatchApplianceCommand(
      appliance: updated.firstWhere((a) => a.id == applianceId),
      opcode: BleCommandOpcode.setModeOrLevel,
      flagByte: math.max(0, target.type.modes.indexOf(target.activeMode)),
      valueU16: clamped,
      auxByte: clamped,
      summary: '${target.name} level -> $clamped/${target.type.maxPowerLevel}',
    );
  }

  /// Toggles the appliance auxiliary feature (Keep Warm, LED Light, Child Lock, Shake Reminder).
  Future<BleCommandFrame?> toggleApplianceAux(String applianceId) async {
    final target =
        state.appliances.where((a) => a.id == applianceId).firstOrNull;
    if (target == null) return null;

    final nextAux = !target.auxEnabled;
    final updated = state.appliances.map((a) {
      if (a.id != applianceId) return a;
      return a.copyWith(isConnected: true, auxEnabled: nextAux);
    }).toList();
    state = state.copyWith(appliances: updated);

    return _dispatchApplianceCommand(
      appliance: updated.firstWhere((a) => a.id == applianceId),
      opcode: BleCommandOpcode.auxToggle,
      flagByte: nextAux ? 1 : 0,
      valueU16: 0,
      summary:
          '${target.name} ${target.type.auxLabel}: ${nextAux ? "ON" : "OFF"}',
    );
  }

  /// Safety kill-switch: immediately broadcasts Emergency Stop (0x06) and turns OFF all appliances.
  Future<BleCommandFrame> emergencyStopAllAppliances() async {
    final updated = state.appliances
        .map((a) => a.copyWith(isPoweredOn: false, remainingSeconds: 0))
        .toList();
    state = state.copyWith(appliances: updated);
    _ensureTelemetryLoop();

    try {
      HapticFeedback.heavyImpact();
    } catch (_) {}

    final dummyTarget = state.appliances.first;
    return _dispatchApplianceCommand(
      appliance: dummyTarget,
      opcode: BleCommandOpcode.emergencyStopAll,
      flagByte: 0,
      valueU16: 0,
      summary:
          'EMERGENCY STOP ALL — All smart kitchen appliances powered OFF',
    );
  }
}
