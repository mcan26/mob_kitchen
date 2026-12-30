import 'package:equatable/equatable.dart';

export 'appliance_models.dart';
export 'smart_kitchen_hub_state.dart';
export 'wireless_telemetry_models.dart';

enum KitchenDeviceType {
  meatThermometer(
    'meat_thermometer',
    'BLE Smart Meat & Pan Thermometer',
    'GATT 0x181A · Core & Ambient Thermal Sensor',
  ),
  smartScale(
    'smart_scale',
    'BLE Precision Kitchen Scale',
    'GATT 0x181D · 0.1g Precision Load Cell',
  ),
  esp32SensorNode(
    'esp32_node',
    'ESP32 Smart Kitchen IoT Node',
    'Dual-Mode: BLE 5.0 + Wi-Fi WebSocket Telemetry',
  ),
  peerPhone(
    'peer_phone',
    'Co-Op Companion Device (iOS / Android)',
    'Wi-Fi LAN P2P · Real-time Grocery & Cook Sync',
  );

  const KitchenDeviceType(this.id, this.title, this.specSubtitle);
  final String id;
  final String title;
  final String specSubtitle;
}

enum WirelessProtocol {
  bleGatt('BLE 5.0 GATT'),
  wifiLan('Wi-Fi LAN / WS');

  const WirelessProtocol(this.badge);
  final String badge;
}

enum CulinaryTempPreset {
  mediumRareSteak('Medium Rare Steak', 56.0, 210.0),
  mediumSteak('Medium Steak', 62.0, 210.0),
  juicyChicken('Juicy Chicken Breast / Thigh', 74.0, 185.0),
  crispySkinSalmon('Crispy Skin Salmon', 58.0, 175.0),
  deepFryOil('Deep Frying Oil', 180.0, 220.0);

  const CulinaryTempPreset(this.label, this.targetTempC, this.recommendedPanTempC);
  final String label;
  final double targetTempC;
  final double recommendedPanTempC;
}

class SmartKitchenDevice extends Equatable {
  const SmartKitchenDevice({
    required this.id,
    required this.name,
    required this.type,
    required this.protocol,
    required this.rssiDbm,
    required this.batteryPercent,
    this.macOrIpAddress = '',
    this.isConnected = false,
    this.isSimulated = true,
  });

  final String id;
  final String name;
  final KitchenDeviceType type;
  final WirelessProtocol protocol;
  final int rssiDbm;
  final int batteryPercent;
  final String macOrIpAddress;
  final bool isConnected;
  final bool isSimulated;

  /// Signal quality percentage (-100 dBm = 0%, -40 dBm = 100%).
  int get signalQualityPercent => ((rssiDbm + 100) * 100 ~/ 60).clamp(5, 100);

  SmartKitchenDevice copyWith({
    int? rssiDbm,
    int? batteryPercent,
    String? macOrIpAddress,
    bool? isConnected,
    bool? isSimulated,
  }) {
    return SmartKitchenDevice(
      id: id,
      name: name,
      type: type,
      protocol: protocol,
      rssiDbm: rssiDbm ?? this.rssiDbm,
      batteryPercent: batteryPercent ?? this.batteryPercent,
      macOrIpAddress: macOrIpAddress ?? this.macOrIpAddress,
      isConnected: isConnected ?? this.isConnected,
      isSimulated: isSimulated ?? this.isSimulated,
    );
  }

  @override
  List<Object?> get props => [
        id,
        name,
        type,
        protocol,
        rssiDbm,
        batteryPercent,
        macOrIpAddress,
        isConnected,
        isSimulated,
      ];
}
