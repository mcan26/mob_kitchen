import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../shopping/providers/shopping_providers.dart';
import '../data/lan_sync_engine.dart';
import '../data/wireless_seed_catalog.dart';
import '../domain/entities/smart_kitchen_device.dart';
import '../domain/services/kitchen_physics_simulator.dart';

part 'wireless_ble_appliances_mixin.dart';
part 'wireless_lan_coop_mixin.dart';

abstract class _SmartKitchenHubBase extends StateNotifier<SmartKitchenHubState> {
  _SmartKitchenHubBase(this._ref, this._engine, super.initialState);

  final Ref _ref;
  final LanSyncAndBleCodecEngine _engine;
  Timer? _telemetryTicker;
  StreamSubscription<dynamic>? _bleEventSubscription;
  final math.Random _rng = math.Random(42);
  int _physicsTickCount = 0;

  void _ensureTelemetryLoop();

  void _applyDecodedApplianceFrame(
    Map<String, int> decoded, {
    required String senderDevice,
    required String rawHex,
  });
}

class SmartKitchenHubNotifier extends _SmartKitchenHubBase
    with _WirelessLanCoOpMixin, _WirelessBleAppliancesMixin {
  SmartKitchenHubNotifier(Ref ref)
      : super(
          ref,
          LanSyncAndBleCodecEngine(),
          const SmartKitchenHubState(
            devices: defaultSmartKitchenDevices,
            appliances: defaultSmartKitchenAppliances,
          ),
        ) {
    _engine.onPacketReceived = _handleIncomingWirelessPacket;
    _engine.onClientCountChanged = _handleClientCountChanged;
    _engine.onPeerDiscovered = _handleUdpPeerDiscovered;
    _listenToNativeBleEvents();
  }

  static const MethodChannel nativeNetworkChannel =
      MethodChannel('com.mobkitchen/native_network');
  static const MethodChannel nativeBleChannel =
      MethodChannel('com.mobkitchen/native_ble');
  static const EventChannel nativeBleEventChannel =
      EventChannel('com.mobkitchen/native_ble_events');

  void _handleClientCountChanged(int wsClientCount) {
    if (!mounted) return;
    final peerConnectedCount = state.devices
        .where((d) => d.isConnected && d.type == KitchenDeviceType.peerPhone)
        .length;
    state = state.copyWith(
      connectedPeerCount: math.max(peerConnectedCount, wsClientCount),
    );
  }

  /// Queries Android (`ConnectivityManager` / `WifiManager` / `BluetoothManager`)
  /// or iOS (`CoreBluetooth` / BSD `ifaddrs`) native network diagnostics.
  Future<NativeNetworkDiagnostics> refreshNativeNetworkDiagnostics() async {
    try {
      final raw = await nativeNetworkChannel
          .invokeMapMethod<String, dynamic>('getNativeNetworkDiagnostics');
      if (raw != null && raw.isNotEmpty) {
        final diag = NativeNetworkDiagnostics.fromMap(
          raw,
          isFromNativeChannel: true,
        );
        if (mounted) {
          final ip =
              diag.ipv4Address.isNotEmpty && diag.ipv4Address != '127.0.0.1'
                  ? diag.ipv4Address
                  : state.localIpAddress;
          state = state.copyWith(
            nativeDiagnostics: diag,
            localIpAddress: ip,
          );
        }
        return diag;
      }
    } catch (_) {
      // Headless test environment or simulator fallback.
    }

    final ip = await LanSyncAndBleCodecEngine.resolveLocalIpv4();
    final fallback = state.nativeDiagnostics.copyWith(
      ipv4Address: ip,
      isFromNativeChannel: false,
    );
    if (mounted) {
      state = state.copyWith(
        nativeDiagnostics: fallback,
        localIpAddress: ip,
      );
    }
    return fallback;
  }

  /// Scans simulated/local kitchen sensors and refreshes native OS radio diagnostics.
  Future<void> scanForDevices() async {
    if (state.isScanning) return;
    state = state.copyWith(isScanning: true);

    final diag = await refreshNativeNetworkDiagnostics();
    if (_engine.isUdpDiscoveryRunning) {
      _engine.sendUdpBeacon(
        localIp: diag.ipv4Address,
        lanPort: state.lanPort,
        roomCode: state.roomCode,
      );
    }
    await Future<void>.delayed(const Duration(milliseconds: 600));
    if (!mounted) return;

    final refreshed = state.devices.map((d) {
      final jitter = _rng.nextInt(5) - 2;
      return d.copyWith(rssiDbm: (d.rssiDbm + jitter).clamp(-85, -42));
    }).toList();

    state = state.copyWith(
      isScanning: false,
      localIpAddress: diag.ipv4Address,
      devices: refreshed,
    );
  }

  /// Toggles connection for a BLE sensor or Wi-Fi kitchen node.
  void toggleDeviceConnection(String deviceId) {
    final updated = state.devices.map((d) {
      if (d.id == deviceId) {
        return d.copyWith(isConnected: !d.isConnected);
      }
      return d;
    }).toList();

    final peerConnectedCount = updated
        .where((d) => d.isConnected && d.type == KitchenDeviceType.peerPhone)
        .length;

    final toggledDevice = updated.firstWhere((d) => d.id == deviceId);
    final event = WirelessSyncEvent(
      id: 'evt_${DateTime.now().microsecondsSinceEpoch}',
      type: toggledDevice.isConnected ? 'connect' : 'disconnect',
      senderDevice: toggledDevice.name,
      description: toggledDevice.isConnected
          ? 'Connected via ${toggledDevice.protocol.badge} (${toggledDevice.rssiDbm} dBm).'
          : 'Device disconnected.',
      timestamp: DateTime.now(),
    );

    state = state.copyWith(
      devices: updated,
      connectedPeerCount:
          math.max(peerConnectedCount, _engine.connectedClientsCount),
      syncEvents: [event, ...state.syncEvents.take(19)],
    );

    try {
      HapticFeedback.mediumImpact();
    } catch (_) {}

    _ensureTelemetryLoop();
  }

  @override
  void _ensureTelemetryLoop() {
    if (state.hasConnectedThermometer ||
        state.hasConnectedScale ||
        state.hasActiveAppliances) {
      if (_telemetryTicker == null || !_telemetryTicker!.isActive) {
        _telemetryTicker = Timer.periodic(const Duration(seconds: 1), (_) {
          if (!mounted) return;
          _physicsTickCount++;
          final nextState = KitchenPhysicsSimulator.tick(
            current: state,
            tickCount: _physicsTickCount,
            rng: _rng,
          );
          if (nextState != null) {
            state = nextState;
          }
        });
      }
    } else {
      _telemetryTicker?.cancel();
      _telemetryTicker = null;
    }
  }

  /// Applies a culinary target temperature preset (e.g. 56°C Medium-Rare Steak, 74°C Chicken).
  void applyTempPreset(CulinaryTempPreset preset) {
    state = state.copyWith(
      thermometer: state.thermometer.copyWith(
        targetTempC: preset.targetTempC,
        ambientTempC: preset.recommendedPanTempC,
      ),
    );
  }

  void setCustomTargetTemp(double targetC) {
    state = state.copyWith(
      thermometer: state.thermometer.copyWith(targetTempC: targetC),
    );
  }

  /// Applies an instant heat burst for live thermal curve demonstrations.
  void simulateHeatBurst({double deltaC = 6.5}) {
    final nextTemp = double.parse(
      (state.thermometer.currentTempC + deltaC)
          .clamp(20.0, 210.0)
          .toStringAsFixed(1),
    );
    final nextHistory = [
      ...state.thermometer.history
          .skip(math.max(0, state.thermometer.history.length - 23)),
      nextTemp,
    ];
    state = state.copyWith(
      thermometer: state.thermometer.copyWith(
        currentTempC: nextTemp,
        rateCPerMinute: 14.5,
        history: nextHistory,
      ),
    );
  }

  void resetThermometerToRoomTemp() {
    state = state.copyWith(
      thermometer: state.thermometer.copyWith(
        currentTempC: 23.5,
        rateCPerMinute: 6.0,
        history: const [23.0, 23.5],
      ),
    );
  }

  /// Zeroes out (tares) the smart kitchen scale at its current raw load.
  void tareScale() {
    state = state.copyWith(
      scale: state.scale.copyWith(
        tareOffsetGrams: state.scale.rawWeightGrams,
        isStable: true,
      ),
    );
  }

  /// Resets both raw weight and tare offset on the smart kitchen scale to zero.
  void resetScale() {
    state = state.copyWith(
      scale: state.scale.copyWith(
        rawWeightGrams: 0.0,
        tareOffsetGrams: 0.0,
        isStable: true,
      ),
    );
  }

  /// Adds weight to the smart kitchen scale (simulation or live load cell update).
  void pourIngredientOnScale(double addedGrams) {
    final nextRaw =
        (state.scale.rawWeightGrams + addedGrams).clamp(0.0, 5000.0);
    state = state.copyWith(
      scale: state.scale.copyWith(
        rawWeightGrams: double.parse(nextRaw.toStringAsFixed(1)),
        isStable: true,
      ),
    );
  }

  void setScaleTarget({
    required double targetGrams,
    required String ingredientName,
  }) {
    state = state.copyWith(
      scale: state.scale.copyWith(
        targetWeightGrams: targetGrams,
        targetIngredientName: ingredientName,
      ),
    );
  }

  @override
  void dispose() {
    _bleEventSubscription?.cancel();
    _telemetryTicker?.cancel();
    _engine.stopServer();
    super.dispose();
  }
}

final smartKitchenHubProvider =
    StateNotifierProvider<SmartKitchenHubNotifier, SmartKitchenHubState>((ref) {
  return SmartKitchenHubNotifier(ref);
});
