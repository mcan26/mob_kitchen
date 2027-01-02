# SimmerLink — Offline-First Smart Kitchen & Multi-Protocol Wireless Ecosystem

**Universitat Jaume I (UJI) · EI-1057 (*Mobile Networks & Devices*)**  
Cross-platform **Flutter** (**Android Kotlin** + **iOS Swift**) smart culinary companion & IoT hardware controller integrating **SQLite WAL offline persistence**, **Native Android Doze Lock-Screen Timer Alarms (`AlarmManager` + `BroadcastReceiver`)**, **Native BLE 5.0 GATT Sensor & Smart Appliance Control**, **ESP32-S3 Embedded Relay Firmware**, **MANET UDP Broadcast Discovery (`:41234`)**, **Full-Duplex WebSocket Co-Op Sync (`:8765`)**, and **Google Gemini 3.5 Flash-Lite Multimodal Vision**.

---

## Build, Analyze & Verification

```bash
flutter pub get
flutter analyze                 # 0 issues
flutter test                    # 155 / 155 tests passing
flutter build apk --release     # Builds 59 MB ARM64 AOT Release APK (60 FPS)
```

- **Release APK Artifact:** `build/app/outputs/flutter-apk/app-release.apk`
- **Presentation Materials (`docs/`):**
  - `docs/UJI_EI1057_ENGLISH_PRESENTATION.pdf` — 14-Slide Widescreen (16:9) English Slide Deck
  - `docs/UJI_EI1057_ENGLISH_SLIDES.html` — Interactive HTML Deck with Live BLE Hex Encoder & Timer
  - `docs/UJI_EI1057_SPEAKER_SCRIPT_AND_QA.pdf` — 17–18 Minute Word-for-Word Speaker Script, Pronunciation Guide & 10-Question Jury Q&A Defense Bank
  - `docs/UJI_EI1057_PRESENTATION.md` — Markdown Master Guide & Demo Playbook

---

## Clean Feature-First Architecture

```text
lib/
├── main.dart / app.dart
├── core/
│   ├── database/        # Drift SQLite (PRAGMA journal_mode = WAL, normalized tables)
│   ├── domain/          # Shared enums: AisleCategory, MeasurementUnit
│   ├── providers/       # appDatabase, sharedPreferences
│   ├── router/          # GoRouter (/, /recipe/:id, /create-recipe, /pantry, /cook/:id, /shopping, /profile, /wireless)
│   └── theme/           # MobColors, MobTheme (InkRipple 60fps), RecipeVisuals & Allergen Shield
└── features/
    ├── wireless/        # 18 focused files: BLE 5.0 GATT Central, 6 Smart Appliances, UDP :41234 & WS :8765
    │   ├── data/        # LanSyncAndBleCodecEngine (665 LOC), wireless_seed_catalog.dart
    │   ├── domain/      # SmartKitchenDevice, ApplianceModels, WirelessTelemetryModels, KitchenPhysicsSimulator
    │   ├── providers/   # SmartKitchenHubNotifier + _WirelessBleAppliancesMixin + _WirelessLanCoOpMixin
    │   └── presentation/# SmartKitchenHubScreen (4 tabs: Radar, Appliances, Telemetry, Wi-Fi Co-Op)
    ├── recipes/         # 16 Seeded Classics + Custom Recipe CRUD, PortionScaler, DiscoveryFeedScreen
    ├── shopping/        # SmartShoppingAggregator (aisle-grouped merge) & SupermarketScreen
    ├── cooking/         # CookModeScreen, Wall-Clock CookTimersNotifier, TimerNotificationService, Sous-Chef
    ├── profile/         # PersonalTasteProfile (equipment, oven-free mode, allergies, spice tolerance)
    ├── subscription/    # ChefProPaywallSheet & freemium trial flow
    └── ai/              # GeminiRecipeServiceImpl (gemini-3.5-flash-lite) & strict English GeminiSchemas

android/app/src/main/kotlin/com/mobkitchen/mob_kitchen/
├── MainActivity.kt       # Native OS Radio Diagnostics (ConnectivityManager, WifiManager, MulticastLock) & Alarm Bridge
├── NativeBleManager.kt   # Custom BLE 5.0 GATT Central (900ms/MAC scan throttle, CCCD 0x2902 queue, API 33+ write)
└── TimerAlarmReceiver.kt # Native BroadcastReceiver + AlarmManager.setAlarmClock + WakeLock lock-screen cooking alarms

ios/Runner/
└── AppDelegate.swift    # iOS CoreBluetooth GATT Central & BSD POSIX getifaddrs (en0 IPv4)

iot_firmware/
└── esp32_smart_kitchen_node.ino # C++ ESP32-S3 BLE GATT Server (0x181A, 0x181D, 0xFFE0) + 7 GPIO Relays
```

---

## Core Mobile Networking & Product Highlights

1. **5-Layer Wireless Protocol Stack Mapped to EI-1057:**
   - **Native OS Radio Bridge (`com.mobkitchen/native_network`):** Queries live Wi-Fi RSSI (dBm), link speed (Mbps), 2.4 GHz vs. 5 GHz carrier frequency, RFC-1918 LAN IPv4, Bluetooth adapter state, and Android `WifiManager.MulticastLock`, complying with Android 12–15 `neverForLocation` privacy flags.
   - **Custom Native BLE 5.0 GATT Central (`com.mobkitchen/native_ble`):** Native Kotlin `BluetoothLeScanner` (`SCAN_MODE_BALANCED`, 900 ms per-MAC throttle) and iOS `CoreBluetooth` supporting sequential CCCD `0x2902` subscriptions, peripheral-to-appliance binding, and a **Raw GATT HEX Writer**.
   - **Bluetooth SIG Binary Sensor Telemetry (`0x181A` & `0x181D`):** 2-byte signed `int16` little-endian temperature (`0x2A6E`, `0.01 °C` precision) and 3-byte weight measurement (`0x2A9D`, `0.1 g` resolution) with Newton's Law thermodynamics fallback (`KitchenPhysicsSimulator`).
   - **8-Byte XOR-Verified BLE Appliance Actuation (`0xFFE0` → `0xFF01`):** Controls 6 smart appliances (**Convection Oven, Airfryer, Induction Hob, Sous-Vide, Smart Kettle, Range Hood**) via unfragmented `[0xA5, appliance, opcode, flag, valLo, valHi, aux, xor]` frames, paired with `esp32_smart_kitchen_node.ino` driving 7 GPIO relays and an instant `0x06 EMERGENCY_STOP_ALL` kill-switch.
   - **Zero-Config MANET UDP Discovery (`:41234`) + Full-Duplex WebSocket Co-Op (`:8765`):** Periodic `/24` directed UDP beacons automatically upgrade to full-duplex WebSockets (with `POST /sync` HTTP fallback) protected against mutual-connection echo storms via a 256-entry `_seenPacketIds` ring buffer.
2. **Offline-First & 60 FPS Mobile Systems Engineering:**
   - Operates at **0 bps** in underground supermarkets via SQLite WAL (`Drift`), prevents lock-screen timer drift via wall-clock `targetEndTime` + native Android `AlarmManager.setAlarmClock` / `TimerAlarmReceiver` Doze wakeups + Home Active Timers Banner, and runs at a locked **60 FPS** via ARM64 AOT compilation, bounded `480×280` GPU image decoding, lazy viewport lists, and dirty-checked 1 Hz physics ticks.
