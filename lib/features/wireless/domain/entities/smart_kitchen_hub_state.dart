import 'package:equatable/equatable.dart';

import 'smart_kitchen_device.dart';

class SmartKitchenHubState extends Equatable {
  const SmartKitchenHubState({
    this.isScanning = false,
    this.isRealBleScanning = false,
    this.bleStatusMessage = 'Ready for BLE 5.0 scan',
    this.simulationModeEnabled = true,
    this.devices = const [],
    this.appliances = const [],
    this.realBlePeripherals = const [],
    this.recentBleCommands = const [],
    this.thermometer = const ThermometerTelemetry(),
    this.scale = const SmartScaleTelemetry(),
    this.isLanHostRunning = false,
    this.isUdpDiscoveryActive = false,
    this.localIpAddress = '192.168.1.42',
    this.lanPort = 8765,
    this.roomCode = 'SIMMER-2026',
    this.connectedPeerCount = 0,
    this.discoveredPeers = const [],
    this.nativeDiagnostics = const NativeNetworkDiagnostics(),
    this.lastSyncedCookStep,
    this.syncEvents = const [],
  });

  final bool isScanning;
  final bool isRealBleScanning;
  final String bleStatusMessage;
  final bool simulationModeEnabled;
  final List<SmartKitchenDevice> devices;
  final List<SmartKitchenAppliance> appliances;
  final List<DiscoveredBlePeripheral> realBlePeripherals;
  final List<BleCommandFrame> recentBleCommands;
  final ThermometerTelemetry thermometer;
  final SmartScaleTelemetry scale;
  final bool isLanHostRunning;
  final bool isUdpDiscoveryActive;
  final String localIpAddress;
  final int lanPort;
  final String roomCode;
  final int connectedPeerCount;
  final List<String> discoveredPeers;
  final NativeNetworkDiagnostics nativeDiagnostics;
  final String? lastSyncedCookStep;
  final List<WirelessSyncEvent> syncEvents;

  bool get hasConnectedThermometer => devices.any(
        (d) =>
            d.isConnected &&
            (d.type == KitchenDeviceType.meatThermometer ||
                d.type == KitchenDeviceType.esp32SensorNode),
      );

  bool get hasConnectedScale => devices.any(
        (d) =>
            d.isConnected &&
            (d.type == KitchenDeviceType.smartScale ||
                d.type == KitchenDeviceType.esp32SensorNode),
      );

  bool get hasActiveAppliances => appliances.any((a) => a.isPoweredOn);
  int get activeAppliancesCount => appliances.where((a) => a.isPoweredOn).length;
  int get connectedAppliancesCount => appliances.where((a) => a.isConnected).length;
  int get connectedRealBleCount =>
      realBlePeripherals.where((p) => p.isConnected).length;

  int get connectedDevicesCount =>
      devices.where((d) => d.isConnected).length +
      appliances.where((a) => a.isConnected).length +
      realBlePeripherals.where((p) => p.isConnected).length;
  int get connectedCount => connectedDevicesCount;
  double get probeCurrentTempC => thermometer.currentTempC;
  double get probeTargetTempC => thermometer.targetTempC;
  bool get isTargetTempReached => thermometer.isTargetReached;
  double get scaleNetWeightG => scale.netWeightGrams;
  bool get isLanServerRunning => isLanHostRunning;

  SmartKitchenHubState copyWith({
    bool? isScanning,
    bool? isRealBleScanning,
    String? bleStatusMessage,
    bool? simulationModeEnabled,
    List<SmartKitchenDevice>? devices,
    List<SmartKitchenAppliance>? appliances,
    List<DiscoveredBlePeripheral>? realBlePeripherals,
    List<BleCommandFrame>? recentBleCommands,
    ThermometerTelemetry? thermometer,
    SmartScaleTelemetry? scale,
    bool? isLanHostRunning,
    bool? isUdpDiscoveryActive,
    String? localIpAddress,
    int? lanPort,
    String? roomCode,
    int? connectedPeerCount,
    List<String>? discoveredPeers,
    NativeNetworkDiagnostics? nativeDiagnostics,
    String? lastSyncedCookStep,
    List<WirelessSyncEvent>? syncEvents,
  }) {
    return SmartKitchenHubState(
      isScanning: isScanning ?? this.isScanning,
      isRealBleScanning: isRealBleScanning ?? this.isRealBleScanning,
      bleStatusMessage: bleStatusMessage ?? this.bleStatusMessage,
      simulationModeEnabled: simulationModeEnabled ?? this.simulationModeEnabled,
      devices: devices ?? this.devices,
      appliances: appliances ?? this.appliances,
      realBlePeripherals: realBlePeripherals ?? this.realBlePeripherals,
      recentBleCommands: recentBleCommands ?? this.recentBleCommands,
      thermometer: thermometer ?? this.thermometer,
      scale: scale ?? this.scale,
      isLanHostRunning: isLanHostRunning ?? this.isLanHostRunning,
      isUdpDiscoveryActive: isUdpDiscoveryActive ?? this.isUdpDiscoveryActive,
      localIpAddress: localIpAddress ?? this.localIpAddress,
      lanPort: lanPort ?? this.lanPort,
      roomCode: roomCode ?? this.roomCode,
      connectedPeerCount: connectedPeerCount ?? this.connectedPeerCount,
      discoveredPeers: discoveredPeers ?? this.discoveredPeers,
      nativeDiagnostics: nativeDiagnostics ?? this.nativeDiagnostics,
      lastSyncedCookStep: lastSyncedCookStep ?? this.lastSyncedCookStep,
      syncEvents: syncEvents ?? this.syncEvents,
    );
  }

  @override
  List<Object?> get props => [
        isScanning,
        isRealBleScanning,
        bleStatusMessage,
        simulationModeEnabled,
        devices,
        appliances,
        realBlePeripherals,
        recentBleCommands,
        thermometer,
        scale,
        isLanHostRunning,
        isUdpDiscoveryActive,
        localIpAddress,
        lanPort,
        roomCode,
        connectedPeerCount,
        discoveredPeers,
        nativeDiagnostics,
        lastSyncedCookStep,
        syncEvents,
      ];
}
