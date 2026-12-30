import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

/// Binary payload codecs for BLE GATT (0x181A Environmental Sensing, 0x181D Weight Scale,
/// and 0xFFE0 Smart Kitchen Appliance Control) paired with a local Wi-Fi (HTTP + WebSocket
/// + UDP Broadcast :41234 MANET) peer-to-peer synchronization engine.
class LanSyncAndBleCodecEngine {
  static const int defaultUdpDiscoveryPort = 41234;

  /// Standard Bluetooth SIG & SimmerLink Kitchen Appliance Control GATT UUIDs.
  static const String bleEnvSensingServiceUuid =
      '0000181a-0000-1000-8000-00805f9b34fb';
  static const String bleTemperatureCharUuid =
      '00002a6e-0000-1000-8000-00805f9b34fb';
  static const String bleWeightScaleServiceUuid =
      '0000181d-0000-1000-8000-00805f9b34fb';
  static const String bleWeightMeasurementCharUuid =
      '00002a9d-0000-1000-8000-00805f9b34fb';
  static const String bleKitchenControlServiceUuid =
      '0000ffe0-0000-1000-8000-00805f9b34fb';
  static const String bleKitchenControlWriteCharUuid =
      '0000ff01-0000-1000-8000-00805f9b34fb';
  static const String bleKitchenControlNotifyCharUuid =
      '0000ff02-0000-1000-8000-00805f9b34fb';
  static const int bleCommandMagicHeader = 0xA5;

  HttpServer? _httpServer;
  RawDatagramSocket? _udpSocket;
  Timer? _udpBeaconTimer;
  final Set<WebSocket> _connectedSockets = {};
  final Map<String, WebSocket> _outboundSocketsByEndpoint = {};
  final Set<String> _seenPacketIds = {};
  int _packetSequence = 0;
  String? _configuredPeerIp;
  int? _configuredPeerPort;

  void Function(Map<String, dynamic> packet)? onPacketReceived;
  void Function(int clientCount)? onClientCountChanged;
  void Function(Map<String, dynamic> beacon)? onPeerDiscovered;

  bool get isRunning => _httpServer != null;
  int? get boundPort => _httpServer?.port;
  bool get isUdpDiscoveryRunning => _udpSocket != null;
  int? get boundUdpPort => _udpSocket?.port;
  int get connectedClientsCount => _connectedSockets.length;
  String? get configuredPeerIp => _configuredPeerIp;
  int? get configuredPeerPort => _configuredPeerPort;

  String _ensurePacketId(Map<String, dynamic> packet) {
    final existing = packet['_pkt_id']?.toString();
    if (existing != null && existing.isNotEmpty) {
      return existing;
    }
    final generated =
        'pkt_${DateTime.now().microsecondsSinceEpoch}_${++_packetSequence}';
    packet['_pkt_id'] = generated;
    return generated;
  }

  /// Checks whether a packet ID has already been originated or processed by this node.
  /// Returns `true` on first sight and `false` for duplicate/echoed relay frames.
  bool _markPacketSeen(Map<String, dynamic> packet) {
    final id = packet['_pkt_id']?.toString();
    if (id == null || id.isEmpty) return true;
    if (_seenPacketIds.contains(id)) return false;
    if (_seenPacketIds.length >= 256) {
      _seenPacketIds.remove(_seenPacketIds.first);
    }
    _seenPacketIds.add(id);
    return true;
  }

  /// Decodes a BLE GATT 0x2A6E (Temperature Measurement) 16-bit signed little-endian
  /// byte payload (0.01 °C resolution) into degrees Celsius.
  /// Example: `[0xD0, 0x1C]` -> `7376 * 0.01 = 73.76 °C`.
  static double decodeBleTemperatureBytes(List<int> bytes) {
    if (bytes.length < 2) {
      throw const FormatException(
        'BLE temperature payload must be at least 2 bytes.',
      );
    }
    final data = ByteData.sublistView(Uint8List.fromList(bytes));
    final rawHundredths = data.getInt16(0, Endian.little);
    return rawHundredths / 100.0;
  }

  /// Encodes degrees Celsius into a 2-byte little-endian BLE GATT 0x2A6E payload.
  static Uint8List encodeBleTemperatureBytes(double tempC) {
    final data = ByteData(2);
    data.setInt16(0, (tempC * 100).round(), Endian.little);
    return data.buffer.asUint8List();
  }

  /// Decodes a BLE GATT 0x2A9D (Weight Measurement) payload (`flags + uint16` in 0.1g units)
  /// into grams.
  static double decodeBleScaleWeightBytes(List<int> bytes) {
    if (bytes.length < 3) {
      throw const FormatException(
        'BLE scale payload must be at least 3 bytes (flags + uint16).',
      );
    }
    final data = ByteData.sublistView(Uint8List.fromList(bytes));
    final rawDecigrams = data.getUint16(1, Endian.little);
    return rawDecigrams / 10.0;
  }

  /// Encodes grams into a 3-byte (`flags + uint16` 0.1g resolution) BLE GATT 0x2A9D payload.
  static Uint8List encodeBleScaleWeightBytes(double weightGrams) {
    final data = ByteData(3);
    data.setUint8(0, 0x00); // SI units flag
    data.setUint16(
      1,
      (weightGrams * 10).round().clamp(0, 65535),
      Endian.little,
    );
    return data.buffer.asUint8List();
  }

  /// Encodes a BLE GATT 0xFFE0 -> 0xFF01 Smart Kitchen Appliance control command into an
  /// unfragmented 8-byte binary frame (fits well inside default 20-byte BLE ATT MTU):
  /// `[0xA5, applianceCode, opcode, flagByte, valLo, valHi, auxByte, xorChecksum]`
  static Uint8List encodeBleApplianceCommandBytes({
    required int applianceCode,
    required int opcode,
    int flagByte = 0,
    int valueU16 = 0,
    int auxByte = 0,
  }) {
    final data = ByteData(8);
    data.setUint8(0, bleCommandMagicHeader);
    data.setUint8(1, applianceCode & 0xFF);
    data.setUint8(2, opcode & 0xFF);
    data.setUint8(3, flagByte & 0xFF);
    data.setUint16(4, valueU16.clamp(0, 65535), Endian.little);
    data.setUint8(6, auxByte & 0xFF);
    var checksum = 0;
    for (var i = 0; i < 7; i++) {
      checksum ^= data.getUint8(i);
    }
    data.setUint8(7, checksum & 0xFF);
    return data.buffer.asUint8List();
  }

  /// Validates (magic header + XOR checksum) and decodes an 8-byte BLE GATT 0xFF01/0xFF02 frame.
  static Map<String, int> decodeBleApplianceCommandBytes(List<int> bytes) {
    if (bytes.length < 8) {
      throw const FormatException(
        'BLE appliance control frame must be at least 8 bytes.',
      );
    }
    if ((bytes[0] & 0xFF) != bleCommandMagicHeader) {
      throw const FormatException(
        'Invalid BLE appliance frame header (expected 0xA5).',
      );
    }
    var expectedXor = 0;
    for (var i = 0; i < 7; i++) {
      expectedXor ^= bytes[i] & 0xFF;
    }
    if ((bytes[7] & 0xFF) != expectedXor) {
      throw const FormatException(
        'BLE appliance frame XOR checksum mismatch.',
      );
    }
    final data = ByteData.sublistView(Uint8List.fromList(bytes));
    return <String, int>{
      'applianceCode': data.getUint8(1),
      'opcode': data.getUint8(2),
      'flagByte': data.getUint8(3),
      'valueU16': data.getUint16(4, Endian.little),
      'auxByte': data.getUint8(6),
      'checksum': data.getUint8(7),
    };
  }

  /// Formats a byte list as space-separated uppercase HEX (e.g. `A5 01 02 01 08 07 00 A0`).
  static String formatBytesAsHex(List<int> bytes) {
    return bytes
        .map((b) => (b & 0xFF).toRadixString(16).padLeft(2, '0').toUpperCase())
        .join(' ');
  }

  /// Parses a HEX string (e.g. `A5 01 01 01 00 00 00 A5` or `0x01,0x02`) into raw bytes.
  static Uint8List parseHexStringToBytes(String input) {
    final cleaned = input
        .replaceAll(RegExp(r'0x', caseSensitive: false), '')
        .replaceAll(RegExp(r'[^0-9a-fA-F]'), '');
    if (cleaned.isEmpty || cleaned.length.isOdd) {
      throw const FormatException(
        'HEX payload must contain an even number of hex characters.',
      );
    }
    final out = Uint8List(cleaned.length ~/ 2);
    for (var i = 0; i < out.length; i++) {
      out[i] = int.parse(cleaned.substring(i * 2, i * 2 + 2), radix: 16);
    }
    return out;
  }

  /// Builds a zero-configuration UDP Broadcast (Port 41234) MANET node discovery payload.
  static Map<String, dynamic> buildUdpBeaconPayload({
    required String ip,
    required int port,
    required String room,
    required String device,
  }) {
    return <String, dynamic>{
      'type': 'simmer_beacon',
      'ip': ip,
      'port': port,
      'room': room,
      'device': device,
    };
  }

  /// Encodes a UDP Broadcast discovery packet into UTF-8 bytes.
  static Uint8List encodeUdpBeaconBytes({
    required String ip,
    required int port,
    required String room,
    required String device,
  }) {
    final payload = buildUdpBeaconPayload(
      ip: ip,
      port: port,
      room: room,
      device: device,
    );
    return Uint8List.fromList(utf8.encode(jsonEncode(payload)));
  }

  /// Validates and decodes incoming UDP datagram bytes for `simmer_beacon` or `mob_beacon`.
  static Map<String, dynamic>? tryDecodeUdpBeaconBytes(List<int> bytes) {
    try {
      final raw = utf8.decode(bytes, allowMalformed: true).trim();
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic> &&
          (decoded['type'] == 'simmer_beacon' ||
              decoded['type'] == 'mob_beacon')) {
        return decoded;
      }
    } catch (_) {}
    return null;
  }

  /// Resolves the device's local private Wi-Fi IPv4 address (e.g. `192.168.1.x`).
  static Future<String> resolveLocalIpv4() async {
    try {
      final interfaces = await NetworkInterface.list(
        type: InternetAddressType.IPv4,
        includeLoopback: false,
      );
      for (final iface in interfaces) {
        for (final addr in iface.addresses) {
          if (!addr.isLoopback &&
              (addr.address.startsWith('192.168.') ||
                  addr.address.startsWith('10.') ||
                  addr.address.startsWith('172.'))) {
            return addr.address;
          }
        }
      }
      if (interfaces.isNotEmpty && interfaces.first.addresses.isNotEmpty) {
        return interfaces.first.addresses.first.address;
      }
    } catch (_) {
      // Safe fallback for sandboxed or permission-restricted test environments.
    }
    return '192.168.1.42';
  }

  /// Stores a target peer phone IP and port for HTTP `/sync` fallback delivery.
  void configurePeerEndpoint(String hostIp, [int port = 8765]) {
    _configuredPeerIp = hostIp.trim();
    _configuredPeerPort = port;
  }

  void _removeSocket(WebSocket socket, [String? endpointKey]) {
    final removed = _connectedSockets.remove(socket);
    if (endpointKey != null &&
        _outboundSocketsByEndpoint[endpointKey] == socket) {
      _outboundSocketsByEndpoint.remove(endpointKey);
    } else {
      _outboundSocketsByEndpoint.removeWhere((_, s) => s == socket);
    }
    if (removed) {
      onClientCountChanged?.call(_connectedSockets.length);
    }
  }

  void _registerWebSocket(WebSocket socket, {String? endpointKey}) {
    _connectedSockets.add(socket);
    if (endpointKey != null) {
      _outboundSocketsByEndpoint[endpointKey] = socket;
    }
    onClientCountChanged?.call(_connectedSockets.length);
    socket.listen(
      (data) {
        try {
          final decoded = jsonDecode(data.toString()) as Map<String, dynamic>;
          _ensurePacketId(decoded);
          if (!_markPacketSeen(decoded)) {
            return;
          }
          onPacketReceived?.call(decoded);
          // Relay frame to any additional connected peer phones.
          for (final peer in _connectedSockets.toList()) {
            if (peer != socket) {
              try {
                peer.add(jsonEncode(decoded));
              } catch (_) {
                _removeSocket(peer);
              }
            }
          }
        } catch (_) {}
      },
      onDone: () => _removeSocket(socket, endpointKey),
      onError: (_) => _removeSocket(socket, endpointKey),
    );
  }

  /// Opens a full-duplex `/ws` WebSocket client connection to a peer phone,
  /// reusing an already-open socket to the same endpoint if present.
  Future<bool> connectToPeerWebSocket(String hostIp, [int port = 8765]) async {
    final normalizedHost = hostIp.trim();
    final endpointKey = '$normalizedHost:$port';
    configurePeerEndpoint(normalizedHost, port);

    final existing = _outboundSocketsByEndpoint[endpointKey];
    if (existing != null &&
        _connectedSockets.contains(existing) &&
        existing.readyState == WebSocket.open) {
      return true;
    }

    try {
      final wsUrl = 'ws://$normalizedHost:$port/ws';
      final socket = await WebSocket.connect(wsUrl).timeout(
        const Duration(seconds: 3),
      );
      _registerWebSocket(socket, endpointKey: endpointKey);
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Starts the local HTTP + WebSocket server accepting Android, iOS, and ESP32 peers.
  Future<int> startServer({int preferredPort = 8765}) async {
    if (_httpServer != null) return _httpServer!.port;

    try {
      _httpServer = await HttpServer.bind(
        InternetAddress.anyIPv4,
        preferredPort,
        shared: true,
      );
    } catch (_) {
      // Fall back to an OS-assigned ephemeral port if preferredPort is occupied.
      _httpServer = await HttpServer.bind(
        InternetAddress.anyIPv4,
        0,
        shared: true,
      );
    }

    _httpServer!.listen(_handleHttpRequest, onError: (_) {});
    return _httpServer!.port;
  }

  /// Starts zero-configuration UDP Broadcast (`RawDatagramSocket` Port 41234)
  /// MANET peer discovery (periodic beacon transmitter + listener).
  Future<bool> startUdpDiscovery({
    required String localIp,
    required int lanPort,
    String roomCode = 'MOB-2026',
    String deviceName = 'SimmerLink Node',
    int udpPort = defaultUdpDiscoveryPort,
  }) async {
    stopUdpDiscovery();
    try {
      if (udpPort > 0) {
        try {
          _udpSocket = await RawDatagramSocket.bind(
            InternetAddress.anyIPv4,
            udpPort,
            reuseAddress: true,
            reusePort: true,
          );
        } catch (_) {
          try {
            _udpSocket = await RawDatagramSocket.bind(
              InternetAddress.anyIPv4,
              udpPort,
              reuseAddress: true,
            );
          } catch (_) {
            _udpSocket = await RawDatagramSocket.bind(
              InternetAddress.anyIPv4,
              0,
              reuseAddress: true,
            );
          }
        }
      } else {
        _udpSocket = await RawDatagramSocket.bind(
          InternetAddress.anyIPv4,
          0,
          reuseAddress: true,
        );
      }

      try {
        _udpSocket!.broadcastEnabled = true;
      } catch (_) {}

      final broadcastTargetPort = udpPort > 0
          ? udpPort
          : (_udpSocket!.port > 0
              ? _udpSocket!.port
              : defaultUdpDiscoveryPort);

      _udpSocket!.listen(
        (RawSocketEvent event) {
          if (event == RawSocketEvent.read) {
            while (true) {
              final dg = _udpSocket?.receive();
              if (dg == null) break;
              final beacon = tryDecodeUdpBeaconBytes(dg.data);
              if (beacon != null) {
                final senderIp = beacon['ip']?.toString();
                final senderPort = (beacon['port'] as num?)?.toInt();
                final isSelf = senderIp == localIp && senderPort == lanPort;
                if (!isSelf) {
                  onPeerDiscovered?.call(beacon);
                }
              }
            }
          }
        },
        onError: (_) {},
        cancelOnError: false,
      );

      sendUdpBeacon(
        localIp: localIp,
        lanPort: lanPort,
        roomCode: roomCode,
        deviceName: deviceName,
        targetPort: broadcastTargetPort,
      );

      _udpBeaconTimer = Timer.periodic(const Duration(seconds: 4), (_) {
        sendUdpBeacon(
          localIp: localIp,
          lanPort: lanPort,
          roomCode: roomCode,
          deviceName: deviceName,
          targetPort: broadcastTargetPort,
        );
      });
      return true;
    } catch (_) {
      stopUdpDiscovery();
      return false;
    }
  }

  /// Computes the directed `/24` subnet broadcast address for an IPv4 host
  /// (e.g. `192.168.1.42` -> `192.168.1.255`).
  static String? computeSubnetBroadcastAddress(String ipv4) {
    final parts = ipv4.trim().split('.');
    if (parts.length != 4) return null;
    final octets = <int>[];
    for (final p in parts) {
      final v = int.tryParse(p);
      if (v == null || v < 0 || v > 255) return null;
      octets.add(v);
    }
    if (octets[0] == 127 || octets[0] == 0 || octets[0] >= 224) return null;
    return '${octets[0]}.${octets[1]}.${octets[2]}.255';
  }

  /// Transmits a single UDP MANET discovery datagram to `255.255.255.255:41234`
  /// plus the `/24` directed subnet broadcast address (or an explicit target).
  int sendUdpBeacon({
    required String localIp,
    required int lanPort,
    String roomCode = 'MOB-2026',
    String deviceName = 'SimmerLink Node',
    String targetAddress = '255.255.255.255',
    int? targetPort,
  }) {
    final socket = _udpSocket;
    if (socket == null) return 0;
    final effectivePort = (targetPort != null && targetPort > 0)
        ? targetPort
        : defaultUdpDiscoveryPort;
    final bytes = encodeUdpBeaconBytes(
      ip: localIp,
      port: lanPort,
      room: roomCode,
      device: deviceName,
    );

    var maxBytesSent = 0;
    final targets = <String>{targetAddress};
    if (targetAddress == '255.255.255.255') {
      final subnetBroadcast = computeSubnetBroadcastAddress(localIp);
      if (subnetBroadcast != null) {
        targets.add(subnetBroadcast);
      }
    }

    for (final addr in targets) {
      try {
        final sent = socket.send(
          bytes,
          InternetAddress(addr),
          effectivePort,
        );
        if (sent > maxBytesSent) {
          maxBytesSent = sent;
        }
      } catch (_) {}
    }
    return maxBytesSent;
  }

  void stopUdpDiscovery() {
    _udpBeaconTimer?.cancel();
    _udpBeaconTimer = null;
    try {
      _udpSocket?.close();
    } catch (_) {}
    _udpSocket = null;
  }

  Future<void> _handleHttpRequest(HttpRequest request) async {
    request.response.headers.set('Access-Control-Allow-Origin', '*');
    request.response.headers
        .set('Content-Type', 'application/json; charset=utf-8');

    final path = request.uri.path;

    // 1. Full-duplex WebSocket upgrade (/ws)
    if (path == '/ws' && WebSocketTransformer.isUpgradeRequest(request)) {
      final socket = await WebSocketTransformer.upgrade(request);
      _registerWebSocket(socket);
      return;
    }

    // 2. ESP32 / Remote Companion HTTP POST (/telemetry, /command, or /sync)
    if (request.method == 'POST' &&
        (path == '/telemetry' || path == '/sync' || path == '/command')) {
      try {
        final body = await utf8.decoder.bind(request).join();
        final decoded = jsonDecode(body) as Map<String, dynamic>;
        _ensurePacketId(decoded);
        if (_markPacketSeen(decoded)) {
          onPacketReceived?.call(decoded);
          _broadcastToWebSocketsOnly(decoded);
        }
        request.response
          ..statusCode = HttpStatus.ok
          ..write(jsonEncode({'status': 'ok', 'received': true}));
      } catch (e) {
        request.response
          ..statusCode = HttpStatus.badRequest
          ..write(jsonEncode({'status': 'error', 'message': '$e'}));
      } finally {
        await request.response.close();
      }
      return;
    }

    // 3. Health & capability probe (GET /status)
    request.response
      ..statusCode = HttpStatus.ok
      ..write(
        jsonEncode({
          'service': 'SimmerLink Smart Hub (Android & iOS)',
          'status': 'online',
          'connected_peers': _connectedSockets.length,
          'udp_discovery_port': _udpSocket?.port ?? defaultUdpDiscoveryPort,
          'endpoints': ['/status', '/telemetry', '/sync', '/ws'],
        }),
      );
    await request.response.close();
  }

  void _broadcastToWebSocketsOnly(Map<String, dynamic> payload) {
    final encoded = jsonEncode(payload);
    for (final socket in _connectedSockets.toList()) {
      try {
        socket.add(encoded);
      } catch (_) {
        _removeSocket(socket);
      }
    }
  }

  /// Broadcasts a JSON packet to all connected WebSocket peers, automatically falling back
  /// to HTTP `/sync` delivery when no WebSocket is active and a peer endpoint is configured.
  void broadcastJson(Map<String, dynamic> payload) {
    final outgoing = Map<String, dynamic>.from(payload);
    _ensurePacketId(outgoing);
    _markPacketSeen(outgoing);
    _broadcastToWebSocketsOnly(outgoing);
    if (_connectedSockets.isEmpty &&
        _configuredPeerIp != null &&
        _configuredPeerIp!.isNotEmpty) {
      unawaited(
        sendPacketToPeerHttp(
          hostIp: _configuredPeerIp!,
          port: _configuredPeerPort ?? 8765,
          payload: outgoing,
        ),
      );
    }
  }

  /// Sends a JSON packet via HTTP POST to a peer phone or ESP32 `/sync` endpoint.
  Future<bool> sendPacketToPeerHttp({
    required String hostIp,
    required int port,
    required Map<String, dynamic> payload,
  }) async {
    configurePeerEndpoint(hostIp, port);
    final outgoing = Map<String, dynamic>.from(payload);
    _ensurePacketId(outgoing);
    _markPacketSeen(outgoing);
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 3);
    try {
      final uri = Uri.parse('http://$hostIp:$port/sync');
      final req = await client.postUrl(uri);
      req.headers.contentType = ContentType.json;
      req.write(jsonEncode(outgoing));
      final resp = await req.close();
      return resp.statusCode == HttpStatus.ok;
    } catch (_) {
      return false;
    } finally {
      client.close();
    }
  }

  Future<void> stopServer() async {
    stopUdpDiscovery();
    for (final s in _connectedSockets.toList()) {
      try {
        await s.close();
      } catch (_) {}
    }
    _connectedSockets.clear();
    _outboundSocketsByEndpoint.clear();
    _seenPacketIds.clear();
    onClientCountChanged?.call(0);
    await _httpServer?.close(force: true);
    _httpServer = null;
  }
}
