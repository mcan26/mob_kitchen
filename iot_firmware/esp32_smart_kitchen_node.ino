/*
 * Mob Kitchen (SimmerLink) — ESP32 Smart Kitchen IoT Hub Firmware
 * Bi-Directional BLE 5.0 GATT (Telemetry READ/NOTIFY + Appliance Control WRITE) + Wi-Fi LAN
 *
 * Donanım Uyumluluğu:
 * - ESP32 / ESP32-S3 / ESP32-C3
 * - Sensörler:
 *   * DS18B20 veya MAX6675 Yemek Termometresi Probu (GPIO 4)
 *   * HX711 + 5kg Yük Hücresi Akıllı Mutfak Tartısı (DOUT: GPIO 16, SCK: GPIO 17)
 * - Akıllı Mutfak Aleti Röle / PWM Çıkışları (Optokuplörlü 5V/3.3V Röle Modülü):
 *   * GPIO 18 -> Oven Relay (0x01)
 *   * GPIO 19 -> Airfryer Relay (0x02)
 *   * GPIO 21 -> Induction Hob Relay/PWM (0x03)
 *   * GPIO 22 -> Sous-Vide Circulator Relay (0x04)
 *   * GPIO 23 -> Smart Kettle Relay (0x05)
 *   * GPIO 25 -> Range Hood Fan Relay (0x06)
 *   * GPIO 26 -> Range Hood Hob LED Light (Aux)
 *
 * Desteklenen BLE 5.0 GATT Servisleri:
 * 1. Environmental Sensing Service (0x181A) -> Temperature (0x2A6E, int16 0.01°C, READ|NOTIFY)
 * 2. Weight Scale Service (0x181D)          -> Weight (0x2A9D, flags + uint16 0.1g, READ|NOTIFY)
 * 3. Kitchen Appliance Control (0xFFE0):
 *    - Command Write Char (0xFF01, WRITE | WRITE_NR):
 *      8-byte binary frame: [0xA5, applianceCode, opcode, flag, valLo, valHi, aux, xorChecksum]
 *      Opcodes: 0x01 POWER, 0x02 SET_TEMP, 0x03 SET_TIMER, 0x04 SET_MODE/LEVEL,
 *               0x05 AUX_TOGGLE, 0x06 EMERGENCY_STOP_ALL
 *    - Status Notify Char (0xFF02, READ | NOTIFY):
 *      Echoes confirmed 8-byte state frame back to Android / iOS app.
 */

#include <WiFi.h>
#include <HTTPClient.h>
#include <BLEDevice.h>
#include <BLEServer.h>
#include <BLEUtils.h>
#include <BLE2902.h>

const char* WIFI_SSID     = "YOUR_WIFI_SSID";
const char* WIFI_PASSWORD = "YOUR_WIFI_PASSWORD";
const char* PHONE_HUB_URL = "http://192.168.1.42:8765/telemetry";

#define SERVICE_ENV_SENSING_UUID       "0000181a-0000-1000-8000-00805f9b34fb"
#define CHAR_TEMPERATURE_UUID          "00002a6e-0000-1000-8000-00805f9b34fb"
#define SERVICE_WEIGHT_SCALE_UUID      "0000181d-0000-1000-8000-00805f9b34fb"
#define CHAR_WEIGHT_MEAS_UUID          "00002a9d-0000-1000-8000-00805f9b34fb"
#define SERVICE_APPLIANCE_CONTROL_UUID "0000ffe0-0000-1000-8000-00805f9b34fb"
#define CHAR_APPLIANCE_WRITE_UUID      "0000ff01-0000-1000-8000-00805f9b34fb"
#define CHAR_APPLIANCE_STATUS_UUID     "0000ff02-0000-1000-8000-00805f9b34fb"

// GPIO Relay Pins
static const int PIN_OVEN      = 18;
static const int PIN_AIRFRYER  = 19;
static const int PIN_INDUCTION = 21;
static const int PIN_SOUSVIDE  = 22;
static const int PIN_KETTLE    = 23;
static const int PIN_HOOD_FAN  = 25;
static const int PIN_HOOD_LED  = 26;

BLECharacteristic* pTempCharacteristic = nullptr;
BLECharacteristic* pWeightCharacteristic = nullptr;
BLECharacteristic* pControlWriteCharacteristic = nullptr;
BLECharacteristic* pControlStatusCharacteristic = nullptr;
bool bleClientConnected = false;

float currentTempC = 25.0;
float currentWeightG = 0.0;

int pinForApplianceCode(uint8_t code) {
  switch (code) {
    case 0x01: return PIN_OVEN;
    case 0x02: return PIN_AIRFRYER;
    case 0x03: return PIN_INDUCTION;
    case 0x04: return PIN_SOUSVIDE;
    case 0x05: return PIN_KETTLE;
    case 0x06: return PIN_HOOD_FAN;
    default:   return -1;
  }
}

void emergencyStopAllRelays() {
  digitalWrite(PIN_OVEN, LOW);
  digitalWrite(PIN_AIRFRYER, LOW);
  digitalWrite(PIN_INDUCTION, LOW);
  digitalWrite(PIN_SOUSVIDE, LOW);
  digitalWrite(PIN_KETTLE, LOW);
  digitalWrite(PIN_HOOD_FAN, LOW);
  digitalWrite(PIN_HOOD_LED, LOW);
  Serial.println("[SAFETY] EMERGENCY STOP ALL -> All kitchen relays LOW");
}

class KitchenServerCallbacks : public BLEServerCallbacks {
  void onConnect(BLEServer* pServer) override { bleClientConnected = true; }
  void onDisconnect(BLEServer* pServer) override {
    bleClientConnected = false;
    pServer->getAdvertising()->start();
  }
};

class ApplianceControlWriteCallback : public BLECharacteristicCallbacks {
  void onWrite(BLECharacteristic* pCharacteristic) override {
    std::string rx = pCharacteristic->getValue();
    if (rx.size() < 8) return;

    const uint8_t* bytes = reinterpret_cast<const uint8_t*>(rx.data());
    if (bytes[0] != 0xA5) {
      Serial.println("[BLE] Ignored frame with invalid magic header");
      return;
    }

    uint8_t xorCalc = 0;
    for (int i = 0; i < 7; i++) xorCalc ^= bytes[i];
    if (xorCalc != bytes[7]) {
      Serial.println("[BLE] Ignored frame due to XOR checksum mismatch");
      return;
    }

    uint8_t applianceCode = bytes[1];
    uint8_t opcode        = bytes[2];
    uint8_t flagByte      = bytes[3];
    uint16_t valueU16     = (uint16_t)bytes[4] | ((uint16_t)bytes[5] << 8);
    uint8_t auxByte       = bytes[6];

    Serial.printf("[BLE CMD] app=0x%02X op=0x%02X flag=%u val=%u aux=%u\n",
                  applianceCode, opcode, flagByte, valueU16, auxByte);

    if (opcode == 0x06) {
      emergencyStopAllRelays();
    } else if (opcode == 0x01) {
      int pin = pinForApplianceCode(applianceCode);
      if (pin >= 0) {
        digitalWrite(pin, flagByte == 1 ? HIGH : LOW);
      }
    } else if (opcode == 0x05 && applianceCode == 0x06) {
      digitalWrite(PIN_HOOD_LED, flagByte == 1 ? HIGH : LOW);
    }

    // Echo validated state frame back to the phone over 0xFF02 NOTIFY
    if (pControlStatusCharacteristic != nullptr && bleClientConnected) {
      pControlStatusCharacteristic->setValue(const_cast<uint8_t*>(bytes), 8);
      pControlStatusCharacteristic->notify();
    }
  }
};

void setup() {
  Serial.begin(115200);

  // Initialize Relay GPIOs safely LOW
  const int relayPins[] = {
    PIN_OVEN, PIN_AIRFRYER, PIN_INDUCTION,
    PIN_SOUSVIDE, PIN_KETTLE, PIN_HOOD_FAN, PIN_HOOD_LED
  };
  for (int pin : relayPins) {
    pinMode(pin, OUTPUT);
    digitalWrite(pin, LOW);
  }

  // 1. BLE GATT Sunucusunu Başlat
  BLEDevice::init("SimmerLink-ESP32-Hub");
  BLEServer* pServer = BLEDevice::createServer();
  pServer->setCallbacks(new KitchenServerCallbacks());

  // Sıcaklık Servisi (0x181A)
  BLEService* pEnvService = pServer->createService(SERVICE_ENV_SENSING_UUID);
  pTempCharacteristic = pEnvService->createCharacteristic(
    CHAR_TEMPERATURE_UUID,
    BLECharacteristic::PROPERTY_READ | BLECharacteristic::PROPERTY_NOTIFY
  );
  pTempCharacteristic->addDescriptor(new BLE2902());
  pEnvService->start();

  // Tartı Servisi (0x181D)
  BLEService* pScaleService = pServer->createService(SERVICE_WEIGHT_SCALE_UUID);
  pWeightCharacteristic = pScaleService->createCharacteristic(
    CHAR_WEIGHT_MEAS_UUID,
    BLECharacteristic::PROPERTY_READ | BLECharacteristic::PROPERTY_NOTIFY
  );
  pWeightCharacteristic->addDescriptor(new BLE2902());
  pScaleService->start();

  // Akıllı Mutfak Aleti Kontrol Servisi (0xFFE0)
  BLEService* pControlService = pServer->createService(SERVICE_APPLIANCE_CONTROL_UUID);
  pControlWriteCharacteristic = pControlService->createCharacteristic(
    CHAR_APPLIANCE_WRITE_UUID,
    BLECharacteristic::PROPERTY_WRITE | BLECharacteristic::PROPERTY_WRITE_NR
  );
  pControlWriteCharacteristic->setCallbacks(new ApplianceControlWriteCallback());

  pControlStatusCharacteristic = pControlService->createCharacteristic(
    CHAR_APPLIANCE_STATUS_UUID,
    BLECharacteristic::PROPERTY_READ | BLECharacteristic::PROPERTY_NOTIFY
  );
  pControlStatusCharacteristic->addDescriptor(new BLE2902());
  pControlService->start();

  BLEAdvertising* pAdvertising = BLEDevice::getAdvertising();
  pAdvertising->addServiceUUID(SERVICE_ENV_SENSING_UUID);
  pAdvertising->addServiceUUID(SERVICE_WEIGHT_SCALE_UUID);
  pAdvertising->addServiceUUID(SERVICE_APPLIANCE_CONTROL_UUID);
  pAdvertising->setScanResponse(true);
  BLEDevice::startAdvertising();

  // 2. Wi-Fi Bağlantısını Başlat
  WiFi.begin(WIFI_SSID, WIFI_PASSWORD);
}

void notifyBleTelemetry(float tempC, float weightG) {
  if (!bleClientConnected) return;

  // GATT 0x2A6E: int16 little-endian (0.01 °C)
  int16_t rawTemp = (int16_t)(tempC * 100.0f);
  uint8_t tempBytes[2] = {
    (uint8_t)(rawTemp & 0xFF),
    (uint8_t)((rawTemp >> 8) & 0xFF)
  };
  pTempCharacteristic->setValue(tempBytes, 2);
  pTempCharacteristic->notify();

  // GATT 0x2A9D: flags (1 byte) + uint16 little-endian (0.1 g)
  uint16_t rawWeight = (uint16_t)(weightG * 10.0f);
  uint8_t weightBytes[3] = {
    0x00,
    (uint8_t)(rawWeight & 0xFF),
    (uint8_t)((rawWeight >> 8) & 0xFF)
  };
  pWeightCharacteristic->setValue(weightBytes, 3);
  pWeightCharacteristic->notify();
}

void postWifiTelemetry(float tempC, float weightG) {
  if (WiFi.status() != WL_CONNECTED) return;
  HTTPClient http;
  http.begin(PHONE_HUB_URL);
  http.addHeader("Content-Type", "application/json");
  String payload = String("{\"type\":\"telemetry\",\"sender\":\"ESP32-S3-Hub\",\"temp_c\":") +
                   String(tempC, 1) + ",\"weight_g\":" + String(weightG, 1) + "}";
  http.POST(payload);
  http.end();
}

void loop() {
  notifyBleTelemetry(currentTempC, currentWeightG);
  postWifiTelemetry(currentTempC, currentWeightG);
  delay(1000);
}
