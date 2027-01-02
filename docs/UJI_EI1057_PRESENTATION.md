# SimmerLink — 14-Slide / 17-Minute English Oral Presentation Master Guide
**Universitat Jaume I (UJI) · EI-1057 (*Mobile Networks & Devices*) · Prof. Dr. Raúl Marín Prades**

---

## 1. Presentation Package Overview (`docs/`)

All presentation deliverables have been updated to match the refactored 4-tab, 18-file modular wireless codebase (`155 / 155` passing tests, `0` analyzer issues, 59 MB ARM64 AOT `app-release.apk`) and the official UJI evaluation documents (`oralenglish rubric_02.pdf` and `TheLanguageofPresentationsResources.pdf`):

1. **`docs/UJI_EI1057_ENGLISH_PRESENTATION.pdf`** *(generated from `UJI_EI1057_ENGLISH_SLIDES.html`)*
   - **14 Widescreen (16:9) Visual Slides** with architecture SVGs, 8-byte BLE XOR packet diagrams, ESP32 hardware relay block diagrams, MANET/WebSocket sequence flows, 4-tab 100% English mobile UI mockups, and performance metrics.
2. **`docs/UJI_EI1057_SPEAKER_SCRIPT_AND_QA.pdf`** *(generated from `UJI_EI1057_SPEAKER_SCRIPT_AND_QA.html`)*
   - **17–18 Minute Word-for-Word English Script (~2,700 spoken words)** with explicit academic signposting phrases, body-language/eye-contact cues, a technical **Pronunciation Cheat Sheet**, solo vs. 2-speaker timing splits, and a **10-Question Jury Q&A Defense Bank**.

---

## 2. Rubric Alignment Checklist (`oralenglish rubric_02.pdf` — Target: 10/10)

| UJI Rubric Category | Target Score (10–9 Excellent) | How Our Package Guarantees It |
| :--- | :--- | :--- |
| **Pronunciation** | Pronounces all words correctly and speaks clearly | Dedicated pronunciation phonetic guide at top of Speaker Script (`SQLite`, `GATT`, `peripheral`, `characteristic`, `endian`, `datagram`, `sous-vide`, `thermodynamics`). |
| **Vocabulary & Grammar** | Appropriately uses correct academic & technical English | Formal B2/C1 academic signposting language from `TheLanguageofPresentationsResources.pdf` and exact IEEE/Bluetooth SIG terminology. |
| **Content** | Addresses all or more of the topics on the assignment sheet | Covers EI-1057 Chapters 1–9: Android ART/DEX/AOT compilation, `AndroidManifest.xml` API 31–36 privacy permissions, `ConnectivityManager`/`WifiManager`/`MulticastLock`, custom Kotlin/Swift BLE 5.0 GATT Central, 2B/3B/8B XOR binary framing, ESP32 GPIO relays, UDP `:41234` MANET discovery, and TCP WebSocket `:8765` echo-safe sync. |
| **Body Language & Poise** | Relaxed, self-confident delivery with clear inflection | Explicit `[STAND TALL]`, `[GESTURE]`, `[PAUSE]` stage cues embedded in every slide block + calm 130 wpm pacing across 17+ minutes. |
| **Eye Contact** | Holds attention of entire audience | Visual-first slides (diagrams, tables, byte boxes, mockups — zero walls of prose to read off the projector). |
| **Grammar Mistakes & Typos** | 0 grammar mistakes, 0 mixed-language leftovers | 100% English across all 14 slides, 4 phone UI mockups, and 10 Q&A cards (zero Turkish leftovers). |
| **Use of Graphics, Tables & Images** | Relevant, high-quality tables, illustrations, and graphs | Custom vector SVG architecture diagrams, BLE lifecycle pipelines, ESP32 relay schematics, Newton heating curve graphs, protocol comparison matrices, and 4-tab phone mockups. |
| **Creativity** | Creative, engaging, and spontaneous delivery | Steve Jobs *"Connecting the Dots"* narrative arc + live interactive BLE Hex Encoder in HTML slides + deterministic 4-tab Android Release APK live demo. |

---

## 3. Slide-by-Slide Time Budget (17m 45s Total · Solo or 2-Speaker Split)

### Part I — Mobile Constraints, Clean Architecture & Native OS Bridges (`0:00 – 8:50`)
- **Slide 1 (`0:00 – 1:15`):** Title, Steve Jobs *"Connecting the Dots"* Hook & 6-Stage Visual Roadmap
- **Slide 2 (`1:15 – 2:30`):** Four Physical & Networking Challenges in a Real Kitchen (0 bps Dead Zones, OS Doze, Cloud Latency, Multi-Phone Discovery)
- **Slide 3 (`2:30 – 3:45`):** Decoupled 4-Layer Architecture (`22,419 LOC`), 3 Native Kotlin Bridges (`MainActivity`, `NativeBleManager`, `TimerAlarmReceiver`) & Android ART (`classes.dex`) + ARM64 AOT Execution (`app-release.apk`)
- **Slide 4 (`3:45 – 5:00`):** Offline-First Relational SQLite (`Drift` WAL Mode), Global Wall-Clock Timers + Home Active Timers Banner, & Native Android `AlarmManager.setAlarmClock` Lock-Screen Wakeups
- **Slide 5 (`5:00 – 6:15`):** Five Wireless Networking Layers Mapped to EI-1057 (Native Radio, WPAN Sensors, WPAN Control, MANET UDP, WLAN WS + WWAN HTTPS)
- **Slide 6 (`6:15 – 7:30`):** Native Android Kotlin (`MainActivity.kt`) & iOS Swift (`AppDelegate.swift`) Radio Diagnostics, `MulticastLock`, and `neverForLocation` Privacy
- **Slide 7 (`7:30 – 8:50`):** Custom Native BLE 5.0 GATT Central (`NativeBleManager.kt` & `CoreBluetooth`), 900 ms Per-MAC Scan Throttling, and CCCD `0x2902` Queueing

### Part II — Binary BLE Protocols, ESP32 Hardware, MANET/WebSocket Co-Op, AI & Live Demo (`8:50 – 17:45`)
- **Slide 8 (`8:50 – 10:10`):** Bluetooth SIG Sensor Binary Framing (`0x181A`/`0x2A6E` 2-Byte `int16` & `0x181D`/`0x2A9D` 3-Byte Scale) + Newton Thermodynamics
- **Slide 9 (`10:10 – 11:35`):** 8-Byte XOR-Verified BLE Smart Appliance Control Protocol (`0xFFE0` → `0xFF01`), 6 Appliances, Raw GATT Writer & Open vs. Proprietary BLE Analysis
- **Slide 10 (`11:35 – 12:45`):** Dual-Mode ESP32-S3 Embedded C++ Firmware (`esp32_smart_kitchen_node.ino`) Driving 7 GPIO Relays with Closed-Loop `0xFF02` Notify Echo
- **Slide 11 (`12:45 – 14:05`):** Two-Phase Local Co-Op Engine: MANET UDP Broadcast (`:41234`) Discovery → Full-Duplex WebSocket (`:8765`) with 256-ID `_seenPacketIds` Loop Prevention
- **Slide 12 (`14:05 – 15:10`):** WWAN Multimodal Cloud AI (`Gemini 3.5 Flash-Lite` Strict JSON Schema + Allergen Shield + Keyword-Scored Dish Visuals) & 60 FPS Mobile GPU/CPU Performance Engineering
- **Slide 13 (`15:10 – 16:40`):** 4-Tab Smart Kitchen Hub Live Walkthrough (`Device Radar` · `Appliances` · `Live Telemetry` · `Wi-Fi Co-Op`) & `155 / 155` Automated Test Verification
- **Slide 14 (`16:40 – 17:45`):** Conclusion (*"Stay Hungry, Stay Foolish"*), EI-1057 Learning Outcomes (`EIC.3.1–EIC.3.5`) & Inviting Jury Q&A

---

## 4. Live 90-Second Android Demo Checklist (During Slide 13)

1. **Install Release APK beforehand:** `adb install -r build/app/outputs/flutter-apk/app-release.apk`
2. **Tap Bottom Nav → `Appliances` (opens Smart Kitchen BLE & Wireless Hub):**
   - **Tab 1 (`Device Radar`):** Tap **Scan Real BLE** to show physical BLE 5.0 peripherals discovered via `NativeBleManager.kt`; scroll to **Native OS Network & Radio Diagnostics** to show live Wi-Fi Mbps, 5 GHz band, IPv4, and `BT Radio: ON`.
   - **Tab 2 (`Appliances`):** Toggle **Smart Convection Oven** ON, drag temperature slider to `190°C`, point to the live **8-byte XOR HEX frame** in `Recent BLE GATT Binary Command Frames (TX)`, then press red **STOP ALL** (`0x06`).
   - **Tab 3 (`Live Telemetry`):** Tap **Medium Rare Steak (56°C)** → **Simulate Heat (+7.5°C)** to show live Newton curve & ETA; tap **Tare (0.0g)** → **+100g Add** on the Smart Scale.
   - **Tab 4 (`Wi-Fi Co-Op`):** Tap **Start Wireless Co-Op Room** (binds `:8765` WS + `:41234` UDP + Android `MulticastLock`), then tap **Simulate Peer Grocery Check** & **Simulate Peer Cook Mode Step Sync** to show live SQLite & step packets in the Packet Inspector.
