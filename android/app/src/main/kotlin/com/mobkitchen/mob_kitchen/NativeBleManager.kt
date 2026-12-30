package com.mobkitchen.mob_kitchen

import android.Manifest
import android.annotation.SuppressLint
import android.app.Activity
import android.bluetooth.BluetoothAdapter
import android.bluetooth.BluetoothDevice
import android.bluetooth.BluetoothGatt
import android.bluetooth.BluetoothGattCallback
import android.bluetooth.BluetoothGattCharacteristic
import android.bluetooth.BluetoothGattDescriptor
import android.bluetooth.BluetoothManager
import android.bluetooth.BluetoothProfile
import android.bluetooth.le.ScanCallback
import android.bluetooth.le.ScanResult
import android.bluetooth.le.ScanSettings
import android.content.Context
import android.content.pm.PackageManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.util.UUID
import java.util.concurrent.ConcurrentHashMap

class NativeBleManager(
    private val activity: Activity,
    messenger: BinaryMessenger,
) : MethodChannel.MethodCallHandler, EventChannel.StreamHandler {

    companion object {
        const val METHOD_CHANNEL = "com.mobkitchen/native_ble"
        const val EVENT_CHANNEL = "com.mobkitchen/native_ble_events"
        const val BLE_PERMISSION_REQUEST_CODE = 1057

        private val CCCD_UUID: UUID =
            UUID.fromString("00002902-0000-1000-8000-00805f9b34fb")
        private val NOTIFY_CHAR_SHORT_IDS = setOf("2a6e", "2a9d", "ff02")
    }

    private val mainHandler = Handler(Looper.getMainLooper())
    private val methodChannel = MethodChannel(messenger, METHOD_CHANNEL)
    private val eventChannel = EventChannel(messenger, EVENT_CHANNEL)

    private var eventSink: EventChannel.EventSink? = null
    private var isScanning = false
    private var stopScanRunnable: Runnable? = null
    private var pendingScanTimeoutMs: Long? = null
    private var pendingPermissionResult: MethodChannel.Result? = null

    private val connectedGatts = ConcurrentHashMap<String, BluetoothGatt>()
    private val pendingNotifyQueues =
        ConcurrentHashMap<String, ArrayDeque<BluetoothGattCharacteristic>>()
    private val lastScanEmitMsByAddress = ConcurrentHashMap<String, Long>()

    init {
        methodChannel.setMethodCallHandler(this)
        eventChannel.setStreamHandler(this)
    }

    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
        eventSink = events
    }

    override fun onCancel(arguments: Any?) {
        eventSink = null
    }

    private fun emitEvent(payload: Map<String, Any?>) {
        mainHandler.post {
            eventSink?.success(payload)
        }
    }

    private fun getBluetoothAdapter(): BluetoothAdapter? {
        val manager =
            activity.applicationContext.getSystemService(Context.BLUETOOTH_SERVICE) as? BluetoothManager
        return manager?.adapter
    }

    private fun requiredBlePermissions(): Array<String> {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            arrayOf(
                Manifest.permission.BLUETOOTH_SCAN,
                Manifest.permission.BLUETOOTH_CONNECT,
            )
        } else {
            arrayOf(Manifest.permission.ACCESS_FINE_LOCATION)
        }
    }

    private fun hasBlePermissions(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) return true
        return requiredBlePermissions().all { perm ->
            activity.checkSelfPermission(perm) == PackageManager.PERMISSION_GRANTED
        }
    }

    fun onRequestPermissionsResult(
        requestCode: Int,
        grantResults: IntArray,
    ): Boolean {
        if (requestCode != BLE_PERMISSION_REQUEST_CODE) return false
        val granted = grantResults.isNotEmpty() &&
            grantResults.all { it == PackageManager.PERMISSION_GRANTED }
        val result = pendingPermissionResult
        val timeoutMs = pendingScanTimeoutMs ?: 8000L
        pendingPermissionResult = null
        pendingScanTimeoutMs = null

        if (granted) {
            val response = startBleScanInternal(timeoutMs)
            result?.success(response)
        } else {
            result?.success(
                mapOf(
                    "started" to false,
                    "status" to "PERMISSION_DENIED",
                )
            )
        }
        return true
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "startScan" -> {
                val timeoutMs = (call.argument<Number>("timeoutMs")?.toLong() ?: 8000L)
                    .coerceIn(1500L, 30000L)
                if (!hasBlePermissions()) {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                        pendingPermissionResult = result
                        pendingScanTimeoutMs = timeoutMs
                        activity.requestPermissions(
                            requiredBlePermissions(),
                            BLE_PERMISSION_REQUEST_CODE,
                        )
                    } else {
                        result.success(mapOf("started" to false, "status" to "PERMISSION_DENIED"))
                    }
                    return
                }
                result.success(startBleScanInternal(timeoutMs))
            }
            "stopScan" -> {
                stopBleScanInternal("manual")
                result.success(true)
            }
            "connectDevice" -> {
                val deviceId = call.argument<String>("deviceId")
                if (deviceId.isNullOrBlank()) {
                    result.success(false)
                    return
                }
                if (!hasBlePermissions()) {
                    result.success(false)
                    return
                }
                result.success(connectDeviceInternal(deviceId))
            }
            "disconnectDevice" -> {
                val deviceId = call.argument<String>("deviceId")
                if (!deviceId.isNullOrBlank()) {
                    disconnectDeviceInternal(deviceId)
                }
                result.success(true)
            }
            "writeCharacteristic" -> {
                val deviceId = call.argument<String>("deviceId")
                val serviceUuid = call.argument<String>("serviceUuid")
                val charUuid = call.argument<String>("characteristicUuid")
                val rawBytes = call.argument<List<*>>("bytes")
                val withoutResponse = call.argument<Boolean>("withoutResponse") ?: false
                if (deviceId.isNullOrBlank() || serviceUuid.isNullOrBlank() ||
                    charUuid.isNullOrBlank() || rawBytes == null || !hasBlePermissions()
                ) {
                    result.success(false)
                    return
                }
                val bytes = ByteArray(rawBytes.size) { index ->
                    ((rawBytes[index] as? Number)?.toInt() ?: 0).toByte()
                }
                result.success(
                    writeCharacteristicInternal(
                        deviceId = deviceId,
                        serviceUuid = serviceUuid,
                        charUuid = charUuid,
                        bytes = bytes,
                        withoutResponse = withoutResponse,
                    )
                )
            }
            else -> result.notImplemented()
        }
    }

    @SuppressLint("MissingPermission")
    private fun startBleScanInternal(timeoutMs: Long): Map<String, Any> {
        val adapter = getBluetoothAdapter()
            ?: return mapOf("started" to false, "status" to "UNAVAILABLE")
        if (!adapter.isEnabled) {
            return mapOf("started" to false, "status" to "BLUETOOTH_OFF")
        }
        val scanner = adapter.bluetoothLeScanner
            ?: return mapOf("started" to false, "status" to "SCANNER_UNAVAILABLE")

        stopBleScanInternal("restart")
        lastScanEmitMsByAddress.clear()

        return try {
            val settings = ScanSettings.Builder()
                .setScanMode(ScanSettings.SCAN_MODE_BALANCED)
                .build()
            scanner.startScan(null, settings, scanCallback)
            isScanning = true

            val runnable = Runnable { stopBleScanInternal("timeout") }
            stopScanRunnable = runnable
            mainHandler.postDelayed(runnable, timeoutMs)

            mapOf("started" to true, "status" to "SCANNING")
        } catch (t: Throwable) {
            emitEvent(mapOf("event" to "ble_error", "message" to (t.message ?: "Scan failed")))
            mapOf("started" to false, "status" to "ERROR")
        }
    }

    @SuppressLint("MissingPermission")
    private fun stopBleScanInternal(reason: String) {
        stopScanRunnable?.let { mainHandler.removeCallbacks(it) }
        stopScanRunnable = null
        if (!isScanning) return
        isScanning = false
        try {
            getBluetoothAdapter()?.bluetoothLeScanner?.stopScan(scanCallback)
        } catch (_: Throwable) {}
        if (reason != "restart") {
            emitEvent(mapOf("event" to "scan_stopped", "reason" to reason))
        }
    }

    private val scanCallback = object : ScanCallback() {
        @SuppressLint("MissingPermission")
        override fun onScanResult(callbackType: Int, result: ScanResult) {
            val device = result.device ?: return
            val address = device.address ?: return
            val rawName = result.scanRecord?.deviceName ?: device.name
            val serviceUuids = result.scanRecord?.serviceUuids
                ?.map { it.uuid.toString().lowercase() }
                ?: emptyList()

            // Skip ultra-weak unnamed BLE beacon noise to keep UI 60fps
            if (rawName.isNullOrBlank() && serviceUuids.isEmpty() && result.rssi < -90) {
                return
            }

            // Throttle per-MAC scan updates to at most once every 900ms (prevents EventChannel flooding)
            val now = System.currentTimeMillis()
            val lastEmit = lastScanEmitMsByAddress[address] ?: 0L
            if (now - lastEmit < 900L) {
                return
            }
            if (lastScanEmitMsByAddress.size >= 30 && !lastScanEmitMsByAddress.containsKey(address)) {
                return
            }
            lastScanEmitMsByAddress[address] = now

            val advName = if (rawName.isNullOrBlank()) "BLE Device ($address)" else rawName

            emitEvent(
                mapOf(
                    "event" to "scan_result",
                    "deviceId" to address,
                    "name" to advName,
                    "rssi" to result.rssi,
                    "serviceUuids" to serviceUuids,
                )
            )
        }

        override fun onScanFailed(errorCode: Int) {
            isScanning = false
            emitEvent(
                mapOf(
                    "event" to "ble_error",
                    "message" to "BLE scan failed with Android error code $errorCode",
                )
            )
        }
    }

    @SuppressLint("MissingPermission")
    private fun connectDeviceInternal(deviceId: String): Boolean {
        val adapter = getBluetoothAdapter() ?: return false
        if (!adapter.isEnabled) return false
        return try {
            stopBleScanInternal("connecting")
            connectedGatts.remove(deviceId)?.close()
            val device: BluetoothDevice = adapter.getRemoteDevice(deviceId)
            val gatt = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                device.connectGatt(
                    activity.applicationContext,
                    false,
                    createGattCallback(deviceId),
                    BluetoothDevice.TRANSPORT_LE,
                )
            } else {
                device.connectGatt(
                    activity.applicationContext,
                    false,
                    createGattCallback(deviceId),
                )
            }
            if (gatt != null) {
                connectedGatts[deviceId] = gatt
                true
            } else {
                false
            }
        } catch (t: Throwable) {
            emitEvent(mapOf("event" to "ble_error", "message" to (t.message ?: "Connect failed")))
            false
        }
    }

    @SuppressLint("MissingPermission")
    private fun disconnectDeviceInternal(deviceId: String) {
        pendingNotifyQueues.remove(deviceId)
        connectedGatts.remove(deviceId)?.let { gatt ->
            try {
                gatt.disconnect()
                gatt.close()
            } catch (_: Throwable) {}
        }
        emitEvent(
            mapOf(
                "event" to "connection_state",
                "deviceId" to deviceId,
                "connected" to false,
            )
        )
    }

    @SuppressLint("MissingPermission")
    private fun writeCharacteristicInternal(
        deviceId: String,
        serviceUuid: String,
        charUuid: String,
        bytes: ByteArray,
        withoutResponse: Boolean,
    ): Boolean {
        val gatt = connectedGatts[deviceId] ?: return false
        val parsedServiceUuid = runCatching { UUID.fromString(serviceUuid) }.getOrNull()
        val service = (if (parsedServiceUuid != null) gatt.getService(parsedServiceUuid) else null)
            ?: gatt.services.firstOrNull {
                it.uuid.toString().equals(serviceUuid, ignoreCase = true) ||
                    it.uuid.toString().lowercase().contains(serviceUuid.lowercase())
            }
            ?: return false
        val parsedCharUuid = runCatching { UUID.fromString(charUuid) }.getOrNull()
        val characteristic = (if (parsedCharUuid != null) service.getCharacteristic(parsedCharUuid) else null)
            ?: service.characteristics.firstOrNull {
                it.uuid.toString().equals(charUuid, ignoreCase = true) ||
                    it.uuid.toString().lowercase().contains(charUuid.lowercase())
            }
            ?: return false

        val writeType = if (withoutResponse &&
            (characteristic.properties and BluetoothGattCharacteristic.PROPERTY_WRITE_NO_RESPONSE) != 0
        ) {
            BluetoothGattCharacteristic.WRITE_TYPE_NO_RESPONSE
        } else {
            BluetoothGattCharacteristic.WRITE_TYPE_DEFAULT
        }

        return try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                gatt.writeCharacteristic(characteristic, bytes, writeType) ==
                    android.bluetooth.BluetoothStatusCodes.SUCCESS
            } else {
                @Suppress("DEPRECATION")
                characteristic.writeType = writeType
                @Suppress("DEPRECATION")
                characteristic.value = bytes
                @Suppress("DEPRECATION")
                gatt.writeCharacteristic(characteristic)
            }
        } catch (t: Throwable) {
            emitEvent(mapOf("event" to "ble_error", "message" to (t.message ?: "GATT write failed")))
            false
        }
    }

    @SuppressLint("MissingPermission")
    private fun enableNextNotification(deviceId: String, gatt: BluetoothGatt) {
        val queue = pendingNotifyQueues[deviceId] ?: return
        while (queue.isNotEmpty()) {
            val characteristic = queue.removeFirst()
            val ok = gatt.setCharacteristicNotification(characteristic, true)
            if (!ok) continue
            val descriptor = characteristic.getDescriptor(CCCD_UUID) ?: continue
            val value = if ((characteristic.properties and BluetoothGattCharacteristic.PROPERTY_INDICATE) != 0) {
                BluetoothGattDescriptor.ENABLE_INDICATION_VALUE
            } else {
                BluetoothGattDescriptor.ENABLE_NOTIFICATION_VALUE
            }
            try {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                    gatt.writeDescriptor(descriptor, value)
                } else {
                    @Suppress("DEPRECATION")
                    descriptor.value = value
                    @Suppress("DEPRECATION")
                    gatt.writeDescriptor(descriptor)
                }
                return
            } catch (_: Throwable) {}
        }
    }

    private fun createGattCallback(deviceId: String): BluetoothGattCallback {
        return object : BluetoothGattCallback() {
            @SuppressLint("MissingPermission")
            override fun onConnectionStateChange(gatt: BluetoothGatt, status: Int, newState: Int) {
                if (newState == BluetoothProfile.STATE_CONNECTED) {
                    emitEvent(
                        mapOf(
                            "event" to "connection_state",
                            "deviceId" to deviceId,
                            "connected" to true,
                        )
                    )
                    gatt.discoverServices()
                } else if (newState == BluetoothProfile.STATE_DISCONNECTED) {
                    pendingNotifyQueues.remove(deviceId)
                    connectedGatts.remove(deviceId)?.close()
                    emitEvent(
                        mapOf(
                            "event" to "connection_state",
                            "deviceId" to deviceId,
                            "connected" to false,
                        )
                    )
                }
            }

            @SuppressLint("MissingPermission")
            override fun onServicesDiscovered(gatt: BluetoothGatt, status: Int) {
                if (status != BluetoothGatt.GATT_SUCCESS) return
                val serviceUuids = mutableListOf<String>()
                val writableChars = mutableListOf<String>()
                val notifyQueue = ArrayDeque<BluetoothGattCharacteristic>()

                for (service in gatt.services) {
                    val sUuid = service.uuid.toString().lowercase()
                    serviceUuids.add(sUuid)
                    for (char in service.characteristics) {
                        val cUuid = char.uuid.toString().lowercase()
                        val props = char.properties
                        val isWritable =
                            (props and BluetoothGattCharacteristic.PROPERTY_WRITE) != 0 ||
                                (props and BluetoothGattCharacteristic.PROPERTY_WRITE_NO_RESPONSE) != 0
                        if (isWritable) {
                            writableChars.add("$sUuid|$cUuid")
                        }
                        val isNotifiable =
                            (props and BluetoothGattCharacteristic.PROPERTY_NOTIFY) != 0 ||
                                (props and BluetoothGattCharacteristic.PROPERTY_INDICATE) != 0
                        val matchesKnownTelemetry =
                            NOTIFY_CHAR_SHORT_IDS.any { cUuid.contains(it) }
                        if (isNotifiable && matchesKnownTelemetry) {
                            notifyQueue.addLast(char)
                        }
                    }
                }

                emitEvent(
                    mapOf(
                        "event" to "services_discovered",
                        "deviceId" to deviceId,
                        "serviceUuids" to serviceUuids,
                        "writableCharacteristics" to writableChars,
                    )
                )

                if (notifyQueue.isNotEmpty()) {
                    pendingNotifyQueues[deviceId] = notifyQueue
                    enableNextNotification(deviceId, gatt)
                }
            }

            override fun onDescriptorWrite(
                gatt: BluetoothGatt,
                descriptor: BluetoothGattDescriptor,
                status: Int,
            ) {
                enableNextNotification(deviceId, gatt)
            }

            override fun onCharacteristicChanged(
                gatt: BluetoothGatt,
                characteristic: BluetoothGattCharacteristic,
                value: ByteArray,
            ) {
                emitCharacteristicValue(deviceId, characteristic, value)
            }

            @Deprecated("Deprecated in Android API 33")
            override fun onCharacteristicChanged(
                gatt: BluetoothGatt,
                characteristic: BluetoothGattCharacteristic,
            ) {
                if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) {
                    @Suppress("DEPRECATION")
                    val bytes = characteristic.value ?: return
                    emitCharacteristicValue(deviceId, characteristic, bytes)
                }
            }
        }
    }

    private fun emitCharacteristicValue(
        deviceId: String,
        characteristic: BluetoothGattCharacteristic,
        value: ByteArray,
    ) {
        emitEvent(
            mapOf(
                "event" to "characteristic_value",
                "deviceId" to deviceId,
                "serviceUuid" to characteristic.service.uuid.toString().lowercase(),
                "characteristicUuid" to characteristic.uuid.toString().lowercase(),
                "bytes" to value.map { it.toInt() and 0xFF },
            )
        )
    }

    @SuppressLint("MissingPermission")
    fun dispose() {
        stopBleScanInternal("dispose")
        pendingNotifyQueues.clear()
        for ((_, gatt) in connectedGatts) {
            try {
                gatt.disconnect()
                gatt.close()
            } catch (_: Throwable) {}
        }
        connectedGatts.clear()
    }
}
