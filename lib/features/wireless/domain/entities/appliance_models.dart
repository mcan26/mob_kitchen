import 'package:equatable/equatable.dart';

enum SmartApplianceType {
  oven(
    code: 0x01,
    id: 'oven',
    label: 'Smart Oven',
    subtitle: 'BLE GATT 0xFFE0 · Convection & Grill Control',
    minTempC: 50,
    maxTempC: 250,
    tempStepC: 5,
    defaultTempC: 180,
    maxTimerMinutes: 180,
    maxPowerLevel: 0,
    modes: ['Convection', 'Bake', 'Grill', 'Air Roast'],
    auxLabel: 'Fast Pre-Heat',
  ),
  airfryer(
    code: 0x02,
    id: 'airfryer',
    label: 'Smart Airfryer',
    subtitle: 'BLE GATT 0xFFE0 · Basket Crisp & Temp',
    minTempC: 80,
    maxTempC: 200,
    tempStepC: 5,
    defaultTempC: 190,
    maxTimerMinutes: 60,
    maxPowerLevel: 0,
    modes: ['Air Fry', 'Max Crisp', 'Roast', 'Reheat'],
    auxLabel: 'Shake Reminder',
  ),
  inductionHob(
    code: 0x03,
    id: 'induction_hob',
    label: 'Induction Hob',
    subtitle: 'BLE GATT 0xFFE0 · Zone Power 1–9 & Boost',
    minTempC: 60,
    maxTempC: 240,
    tempStepC: 10,
    defaultTempC: 140,
    maxTimerMinutes: 99,
    maxPowerLevel: 9,
    modes: ['Simmer', 'Sauté', 'Sear', 'Boost'],
    auxLabel: 'Child Lock',
  ),
  sousVide(
    code: 0x04,
    id: 'sous_vide',
    label: 'Sous-Vide Cooker',
    subtitle: 'BLE GATT 0xFFE0 · ±0.1°C Immersion Bath',
    minTempC: 40,
    maxTempC: 95,
    tempStepC: 0.5,
    defaultTempC: 56.5,
    maxTimerMinutes: 720,
    maxPowerLevel: 0,
    modes: ['Precision Hold', 'Fast Heat', 'Steak 56°C', 'Poultry 65°C'],
    auxLabel: 'High Circulation',
  ),
  smartKettle(
    code: 0x05,
    id: 'smart_kettle',
    label: 'Smart Kettle / Brewer',
    subtitle: 'BLE GATT 0xFFE0 · Precision Brew Temp',
    minTempC: 60,
    maxTempC: 100,
    tempStepC: 5,
    defaultTempC: 92,
    maxTimerMinutes: 60,
    maxPowerLevel: 0,
    modes: ['Boil 100°C', 'Pour-Over 92°C', 'Green Tea 80°C', 'Warm 60°C'],
    auxLabel: 'Keep Warm',
  ),
  rangeHood(
    code: 0x06,
    id: 'range_hood',
    label: 'Smart Range Hood',
    subtitle: 'BLE GATT 0xFFE0 · Extractor Fan & LED',
    minTempC: 0,
    maxTempC: 0,
    tempStepC: 0,
    defaultTempC: 0,
    maxTimerMinutes: 60,
    maxPowerLevel: 4,
    modes: ['Eco', 'Normal', 'High', 'Turbo'],
    auxLabel: 'Hob LED Light',
  );

  const SmartApplianceType({
    required this.code,
    required this.id,
    required this.label,
    required this.subtitle,
    required this.minTempC,
    required this.maxTempC,
    required this.tempStepC,
    required this.defaultTempC,
    required this.maxTimerMinutes,
    required this.maxPowerLevel,
    required this.modes,
    required this.auxLabel,
  });

  final int code;
  final String id;
  final String label;
  final String subtitle;
  final double minTempC;
  final double maxTempC;
  final double tempStepC;
  final double defaultTempC;
  final int maxTimerMinutes;
  final int maxPowerLevel;
  final List<String> modes;
  final String auxLabel;

  bool get supportsTemperature => maxTempC > 0;
  bool get supportsPowerLevel => maxPowerLevel > 0;

  static SmartApplianceType? fromCode(int code) {
    for (final value in SmartApplianceType.values) {
      if (value.code == code) return value;
    }
    return null;
  }
}

enum BleCommandOpcode {
  power(0x01, 'POWER'),
  setTemp(0x02, 'SET_TEMP'),
  setTimer(0x03, 'SET_TIMER'),
  setModeOrLevel(0x04, 'SET_MODE'),
  auxToggle(0x05, 'AUX_TOGGLE'),
  emergencyStopAll(0x06, 'EMERGENCY_STOP_ALL'),
  scaleTare(0x07, 'SCALE_TARE'),
  probeTargetTemp(0x08, 'PROBE_TARGET');

  const BleCommandOpcode(this.code, this.label);
  final int code;
  final String label;
}

class BleCommandFrame extends Equatable {
  const BleCommandFrame({
    required this.id,
    required this.targetDeviceId,
    required this.targetName,
    required this.applianceCode,
    required this.opcode,
    required this.rawBytes,
    required this.hexString,
    required this.deliveredViaRealBle,
    required this.summary,
    required this.timestamp,
  });

  final String id;
  final String targetDeviceId;
  final String targetName;
  final int applianceCode;
  final int opcode;
  final List<int> rawBytes;
  final String hexString;
  final bool deliveredViaRealBle;
  final String summary;
  final DateTime timestamp;

  @override
  List<Object?> get props => [
        id,
        targetDeviceId,
        targetName,
        applianceCode,
        opcode,
        rawBytes,
        hexString,
        deliveredViaRealBle,
        summary,
        timestamp,
      ];
}

class SmartKitchenAppliance extends Equatable {
  const SmartKitchenAppliance({
    required this.id,
    required this.name,
    required this.type,
    required this.macAddress,
    this.gattServiceUuid = '0000ffe0-0000-1000-8000-00805f9b34fb',
    this.gattWriteCharUuid = '0000ff01-0000-1000-8000-00805f9b34fb',
    this.isConnected = false,
    this.isSimulated = true,
    this.isPoweredOn = false,
    this.currentTempC = 24.0,
    this.targetTempC = 180.0,
    this.timerMinutes = 0,
    this.remainingSeconds = 0,
    this.activeMode = 'Convection',
    this.powerLevel = 1,
    this.auxEnabled = false,
    this.rssiDbm = -54,
    this.boundBleDeviceId,
    this.lastCommandHex,
  });

  final String id;
  final String name;
  final SmartApplianceType type;
  final String macAddress;
  final String gattServiceUuid;
  final String gattWriteCharUuid;
  final bool isConnected;
  final bool isSimulated;
  final bool isPoweredOn;
  final double currentTempC;
  final double targetTempC;
  final int timerMinutes;
  final int remainingSeconds;
  final String activeMode;
  final int powerLevel;
  final bool auxEnabled;
  final int rssiDbm;
  final String? boundBleDeviceId;
  final String? lastCommandHex;

  bool get isPreheating =>
      isPoweredOn && type.supportsTemperature && currentTempC < targetTempC - 1.5;

  bool get isAtTargetTemp =>
      isPoweredOn && type.supportsTemperature && (currentTempC - targetTempC).abs() <= 1.5;

  SmartKitchenAppliance copyWith({
    String? name,
    String? macAddress,
    String? gattServiceUuid,
    String? gattWriteCharUuid,
    bool? isConnected,
    bool? isSimulated,
    bool? isPoweredOn,
    double? currentTempC,
    double? targetTempC,
    int? timerMinutes,
    int? remainingSeconds,
    String? activeMode,
    int? powerLevel,
    bool? auxEnabled,
    int? rssiDbm,
    String? boundBleDeviceId,
    bool clearBoundBleDeviceId = false,
    String? lastCommandHex,
  }) {
    return SmartKitchenAppliance(
      id: id,
      name: name ?? this.name,
      type: type,
      macAddress: macAddress ?? this.macAddress,
      gattServiceUuid: gattServiceUuid ?? this.gattServiceUuid,
      gattWriteCharUuid: gattWriteCharUuid ?? this.gattWriteCharUuid,
      isConnected: isConnected ?? this.isConnected,
      isSimulated: isSimulated ?? this.isSimulated,
      isPoweredOn: isPoweredOn ?? this.isPoweredOn,
      currentTempC: currentTempC ?? this.currentTempC,
      targetTempC: targetTempC ?? this.targetTempC,
      timerMinutes: timerMinutes ?? this.timerMinutes,
      remainingSeconds: remainingSeconds ?? this.remainingSeconds,
      activeMode: activeMode ?? this.activeMode,
      powerLevel: powerLevel ?? this.powerLevel,
      auxEnabled: auxEnabled ?? this.auxEnabled,
      rssiDbm: rssiDbm ?? this.rssiDbm,
      boundBleDeviceId:
          clearBoundBleDeviceId ? null : (boundBleDeviceId ?? this.boundBleDeviceId),
      lastCommandHex: lastCommandHex ?? this.lastCommandHex,
    );
  }

  @override
  List<Object?> get props => [
        id,
        name,
        type,
        macAddress,
        gattServiceUuid,
        gattWriteCharUuid,
        isConnected,
        isSimulated,
        isPoweredOn,
        currentTempC,
        targetTempC,
        timerMinutes,
        remainingSeconds,
        activeMode,
        powerLevel,
        auxEnabled,
        rssiDbm,
        boundBleDeviceId,
        lastCommandHex,
      ];
}

class DiscoveredBlePeripheral extends Equatable {
  const DiscoveredBlePeripheral({
    required this.id,
    required this.name,
    required this.rssiDbm,
    this.serviceUuids = const [],
    this.writableCharacteristics = const [],
    this.isConnected = false,
    this.boundApplianceId,
  });

  final String id;
  final String name;
  final int rssiDbm;
  final List<String> serviceUuids;
  final List<String> writableCharacteristics;
  final bool isConnected;
  final String? boundApplianceId;

  bool get supportsKitchenControl => serviceUuids.any(
        (u) => u.toLowerCase().contains('ffe0'),
      );

  bool get supportsThermometer => serviceUuids.any(
        (u) => u.toLowerCase().contains('181a'),
      );

  bool get supportsScale => serviceUuids.any(
        (u) => u.toLowerCase().contains('181d'),
      );

  DiscoveredBlePeripheral copyWith({
    String? name,
    int? rssiDbm,
    List<String>? serviceUuids,
    List<String>? writableCharacteristics,
    bool? isConnected,
    String? boundApplianceId,
    bool clearBoundApplianceId = false,
  }) {
    return DiscoveredBlePeripheral(
      id: id,
      name: name ?? this.name,
      rssiDbm: rssiDbm ?? this.rssiDbm,
      serviceUuids: serviceUuids ?? this.serviceUuids,
      writableCharacteristics:
          writableCharacteristics ?? this.writableCharacteristics,
      isConnected: isConnected ?? this.isConnected,
      boundApplianceId:
          clearBoundApplianceId ? null : (boundApplianceId ?? this.boundApplianceId),
    );
  }

  @override
  List<Object?> get props => [
        id,
        name,
        rssiDbm,
        serviceUuids,
        writableCharacteristics,
        isConnected,
        boundApplianceId,
      ];
}
