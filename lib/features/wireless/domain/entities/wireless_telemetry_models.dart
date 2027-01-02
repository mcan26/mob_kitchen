import 'package:equatable/equatable.dart';

class ThermometerTelemetry extends Equatable {
  const ThermometerTelemetry({
    this.currentTempC = 24.5,
    this.targetTempC = 74.0,
    this.ambientTempC = 185.0,
    this.rateCPerMinute = 8.4,
    this.history = const [24.0, 24.5],
  });

  final double currentTempC;
  final double targetTempC;
  final double ambientTempC;
  final double rateCPerMinute;
  final List<double> history;

  bool get isTargetReached => currentTempC >= targetTempC;

  double get progress =>
      targetTempC > 20 ? ((currentTempC - 20) / (targetTempC - 20)).clamp(0.0, 1.0) : 0.0;

  int get estimatedSecondsRemaining {
    if (isTargetReached || rateCPerMinute <= 0.1) return 0;
    final remainingC = targetTempC - currentTempC;
    return ((remainingC / rateCPerMinute) * 60).round().clamp(0, 7200);
  }

  ThermometerTelemetry copyWith({
    double? currentTempC,
    double? targetTempC,
    double? ambientTempC,
    double? rateCPerMinute,
    List<double>? history,
  }) {
    return ThermometerTelemetry(
      currentTempC: currentTempC ?? this.currentTempC,
      targetTempC: targetTempC ?? this.targetTempC,
      ambientTempC: ambientTempC ?? this.ambientTempC,
      rateCPerMinute: rateCPerMinute ?? this.rateCPerMinute,
      history: history ?? this.history,
    );
  }

  @override
  List<Object?> get props => [
        currentTempC,
        targetTempC,
        ambientTempC,
        rateCPerMinute,
        history,
      ];
}

class SmartScaleTelemetry extends Equatable {
  const SmartScaleTelemetry({
    this.rawWeightGrams = 0.0,
    this.tareOffsetGrams = 0.0,
    this.targetWeightGrams = 400.0,
    this.targetIngredientName = 'Chicken / Pasta',
    this.isStable = true,
  });

  final double rawWeightGrams;
  final double tareOffsetGrams;
  final double targetWeightGrams;
  final String targetIngredientName;
  final bool isStable;

  double get netWeightGrams => (rawWeightGrams - tareOffsetGrams).clamp(0.0, 10000.0);

  double get progress =>
      targetWeightGrams > 0 ? (netWeightGrams / targetWeightGrams).clamp(0.0, double.infinity) : 0.0;

  bool get isAtTarget =>
      targetWeightGrams > 0 && (netWeightGrams - targetWeightGrams).abs() <= 5.0;

  SmartScaleTelemetry copyWith({
    double? rawWeightGrams,
    double? tareOffsetGrams,
    double? targetWeightGrams,
    String? targetIngredientName,
    bool? isStable,
  }) {
    return SmartScaleTelemetry(
      rawWeightGrams: rawWeightGrams ?? this.rawWeightGrams,
      tareOffsetGrams: tareOffsetGrams ?? this.tareOffsetGrams,
      targetWeightGrams: targetWeightGrams ?? this.targetWeightGrams,
      targetIngredientName: targetIngredientName ?? this.targetIngredientName,
      isStable: isStable ?? this.isStable,
    );
  }

  @override
  List<Object?> get props => [
        rawWeightGrams,
        tareOffsetGrams,
        targetWeightGrams,
        targetIngredientName,
        isStable,
      ];
}

class WirelessSyncEvent extends Equatable {
  const WirelessSyncEvent({
    required this.id,
    required this.type,
    required this.senderDevice,
    required this.description,
    required this.timestamp,
  });

  final String id;
  final String type;
  final String senderDevice;
  final String description;
  final DateTime timestamp;

  String get summary => description;

  @override
  List<Object?> get props => [id, type, senderDevice, description, timestamp];
}

class NativeNetworkDiagnostics extends Equatable {
  const NativeNetworkDiagnostics({
    this.platform = 'Android ConnectivityManager / iOS NWPathMonitor',
    this.transport = 'WIFI',
    this.isConnected = true,
    this.rssiDbm = -53,
    this.linkSpeedMbps = 433,
    this.frequencyMhz = 5180,
    this.ipv4Address = '192.168.1.42',
    this.bluetoothState = 'ON',
    this.isFromNativeChannel = false,
  });

  final String platform;
  final String transport;
  final bool isConnected;
  final int rssiDbm;
  final int linkSpeedMbps;
  final int frequencyMhz;
  final String ipv4Address;
  final String bluetoothState;
  final bool isFromNativeChannel;

  String get frequencyBandLabel => frequencyMhz >= 4900 ? '5 GHz' : '2.4 GHz';

  factory NativeNetworkDiagnostics.fromMap(
    Map<dynamic, dynamic> map, {
    bool isFromNativeChannel = true,
  }) {
    return NativeNetworkDiagnostics(
      platform: map['platform']?.toString() ?? 'Android / iOS Native',
      transport: map['transport']?.toString() ?? 'WIFI',
      isConnected: map['isConnected'] as bool? ?? true,
      rssiDbm: (map['rssiDbm'] as num?)?.toInt() ?? -53,
      linkSpeedMbps: (map['linkSpeedMbps'] as num?)?.toInt() ?? 433,
      frequencyMhz: (map['frequencyMhz'] as num?)?.toInt() ?? 5180,
      ipv4Address: map['ipv4Address']?.toString() ?? '192.168.1.42',
      bluetoothState: map['bluetoothState']?.toString() ?? 'ON',
      isFromNativeChannel: isFromNativeChannel,
    );
  }

  NativeNetworkDiagnostics copyWith({
    String? platform,
    String? transport,
    bool? isConnected,
    int? rssiDbm,
    int? linkSpeedMbps,
    int? frequencyMhz,
    String? ipv4Address,
    String? bluetoothState,
    bool? isFromNativeChannel,
  }) {
    return NativeNetworkDiagnostics(
      platform: platform ?? this.platform,
      transport: transport ?? this.transport,
      isConnected: isConnected ?? this.isConnected,
      rssiDbm: rssiDbm ?? this.rssiDbm,
      linkSpeedMbps: linkSpeedMbps ?? this.linkSpeedMbps,
      frequencyMhz: frequencyMhz ?? this.frequencyMhz,
      ipv4Address: ipv4Address ?? this.ipv4Address,
      bluetoothState: bluetoothState ?? this.bluetoothState,
      isFromNativeChannel: isFromNativeChannel ?? this.isFromNativeChannel,
    );
  }

  @override
  List<Object?> get props => [
        platform,
        transport,
        isConnected,
        rssiDbm,
        linkSpeedMbps,
        frequencyMhz,
        ipv4Address,
        bluetoothState,
        isFromNativeChannel,
      ];
}
