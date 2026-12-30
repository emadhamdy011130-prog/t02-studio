package com.inkax.t02studio.t02_studio

import android.Manifest
import android.annotation.SuppressLint
import android.bluetooth.BluetoothA2dp
import android.bluetooth.BluetoothAdapter
import android.bluetooth.BluetoothDevice
import android.bluetooth.BluetoothGatt
import android.bluetooth.BluetoothGattCallback
import android.bluetooth.BluetoothGattCharacteristic
import android.bluetooth.BluetoothHeadset
import android.bluetooth.BluetoothManager
import android.bluetooth.BluetoothProfile
import android.bluetooth.le.ScanCallback
import android.bluetooth.le.ScanResult
import android.bluetooth.le.ScanSettings
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.location.Location
import android.location.LocationManager
import android.media.AudioManager
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.provider.Settings
import android.view.KeyEvent
import androidx.core.content.ContextCompat
import java.util.UUID

/**
 * Handles Classic Bluetooth inspection, HFP battery reflection, A2DP/HFP profile checks,
 * BLE scanning (Apple 0x004C proximity + RSSI radar), GATT explorer, media/volume,
 * and last-known GPS location recording.
 */
class BluetoothController(
    private val context: Context,
    private val onEvent: (Map<String, Any?>) -> Unit,
) {
    private val mainHandler = Handler(Looper.getMainLooper())
    private val btManager: BluetoothManager? =
        context.getSystemService(Context.BLUETOOTH_SERVICE) as? BluetoothManager
    val adapter: BluetoothAdapter? get() = btManager?.adapter

    private var a2dpProxy: BluetoothA2dp? = null
    private var hfpProxy: BluetoothHeadset? = null
    private var activeGatt: BluetoothGatt? = null

    private var isScanning = false
    private val smoothedRssi = mutableMapOf<String, Double>()
    private val seenBleDevices = mutableMapOf<String, Map<String, Any?>>()

    private val profileListener = object : BluetoothProfile.ServiceListener {
        override fun onServiceConnected(profile: Int, proxy: BluetoothProfile) {
            when (profile) {
                BluetoothProfile.A2DP -> a2dpProxy = proxy as? BluetoothA2dp
                BluetoothProfile.HEADSET -> hfpProxy = proxy as? BluetoothHeadset
            }
            emitSnapshot()
        }

        override fun onServiceDisconnected(profile: Int) {
            when (profile) {
                BluetoothProfile.A2DP -> a2dpProxy = null
                BluetoothProfile.HEADSET -> hfpProxy = null
            }
        }
    }

    init {
        initProxies()
    }

    fun initProxies() {
        val bt = adapter ?: return
        runCatching { bt.getProfileProxy(context, profileListener, BluetoothProfile.A2DP) }
        runCatching { bt.getProfileProxy(context, profileListener, BluetoothProfile.HEADSET) }
    }

    fun hasConnectPermission(): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            ContextCompat.checkSelfPermission(context, Manifest.permission.BLUETOOTH_CONNECT) ==
                PackageManager.PERMISSION_GRANTED
        } else {
            true
        }
    }

    fun hasScanPermission(): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            ContextCompat.checkSelfPermission(context, Manifest.permission.BLUETOOTH_SCAN) ==
                PackageManager.PERMISSION_GRANTED
        } else {
            ContextCompat.checkSelfPermission(context, Manifest.permission.ACCESS_FINE_LOCATION) ==
                PackageManager.PERMISSION_GRANTED ||
                ContextCompat.checkSelfPermission(context, Manifest.permission.ACCESS_COARSE_LOCATION) ==
                PackageManager.PERMISSION_GRANTED
        }
    }

    fun hasLocationPermission(): Boolean {
        return ContextCompat.checkSelfPermission(context, Manifest.permission.ACCESS_FINE_LOCATION) ==
            PackageManager.PERMISSION_GRANTED ||
            ContextCompat.checkSelfPermission(context, Manifest.permission.ACCESS_COARSE_LOCATION) ==
            PackageManager.PERMISSION_GRANTED
    }

    fun hasNotificationPermission(): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            ContextCompat.checkSelfPermission(context, Manifest.permission.POST_NOTIFICATIONS) ==
                PackageManager.PERMISSION_GRANTED
        } else true
    }

    fun getPermissionsStatus(): Map<String, Any?> = mapOf(
        "bluetoothConnect" to hasConnectPermission(),
        "bluetoothScan" to hasScanPermission(),
        "location" to hasLocationPermission(),
        "notifications" to hasNotificationPermission(),
        "overlay" to Settings.canDrawOverlays(context),
        "sdkInt" to Build.VERSION.SDK_INT,
        "bluetoothEnabled" to (adapter?.isEnabled == true),
        "bluetoothSupported" to (adapter != null),
    )

    @SuppressLint("MissingPermission")
    fun getPairedDevices(): List<Map<String, Any?>> {
        val bt = adapter ?: return emptyList()
        if (!hasConnectPermission()) return emptyList()
        val a2dpConnected = runCatching { a2dpProxy?.connectedDevices?.map { it.address }?.toSet() }
            .getOrNull().orEmpty()
        val hfpConnected = runCatching { hfpProxy?.connectedDevices?.map { it.address }?.toSet() }
            .getOrNull().orEmpty()

        val bonded = runCatching { bt.bondedDevices }.getOrNull().orEmpty()
        return bonded.map { dev ->
            val name = runCatching { dev.name }.getOrNull() ?: "Unknown Device"
            val addr = dev.address
            val battery = readClassicBatteryLevel(dev)
            val uuids = runCatching { dev.uuids?.map { it.uuid.toString().uppercase() } }
                .getOrNull().orEmpty()
            val isT02Candidate = name.contains("inkax", ignoreCase = true) ||
                name.contains("t02", ignoreCase = true) ||
                name.contains("airpod", ignoreCase = true)
            val isA2dp = a2dpConnected.contains(addr)
            val isHfp = hfpConnected.contains(addr)
            val isConnected = isA2dp || isHfp || isAclConnected(dev)

            mapOf(
                "name" to name,
                "address" to addr,
                "bondState" to dev.bondState,
                "type" to deviceTypeName(dev.type),
                "deviceClass" to runCatching { dev.bluetoothClass?.deviceClass ?: 0 }.getOrDefault(0),
                "majorClass" to majorClassName(runCatching { dev.bluetoothClass?.majorDeviceClass ?: 0 }.getOrDefault(0)),
                "isT02Candidate" to isT02Candidate,
                "isConnected" to isConnected,
                "isA2dpConnected" to isA2dp,
                "isHfpConnected" to isHfp,
                "batteryLevel" to battery,
                "uuids" to uuids.map { mapOf("uuid" to it, "label" to classifyUuid(it)) },
                "hasJieLiRcsp" to uuids.any { it.contains("AE00") || it.contains("FD00") },
                "hasAppleAap" to uuids.any { it.contains("74EC2172") },
                "hasSpp" to uuids.any { it.startsWith("00001101") },
            )
        }.sortedWith(
            compareByDescending<Map<String, Any?>> { it["isConnected"] == true }
                .thenByDescending { it["isT02Candidate"] == true }
                .thenBy { (it["name"] as? String).orEmpty() }
        )
    }

    @SuppressLint("MissingPermission")
    fun readClassicBatteryLevel(device: BluetoothDevice): Int {
        return runCatching {
            val m = device.javaClass.getMethod("getBatteryLevel")
            val result = m.invoke(device) as? Int ?: -1
            if (result in 0..100) result else -1
        }.getOrDefault(-1)
    }

    private fun isAclConnected(device: BluetoothDevice): Boolean {
        return runCatching {
            val m = device.javaClass.getMethod("isConnected")
            (m.invoke(device) as? Boolean) ?: false
        }.getOrDefault(false)
    }

    private fun deviceTypeName(type: Int): String = when (type) {
        BluetoothDevice.DEVICE_TYPE_CLASSIC -> "Classic BR/EDR"
        BluetoothDevice.DEVICE_TYPE_LE -> "BLE"
        BluetoothDevice.DEVICE_TYPE_DUAL -> "Dual (Classic + BLE)"
        else -> "Unknown"
    }

    private fun majorClassName(major: Int): String = when (major) {
        0x0400 -> "Audio / Video"
        0x0200 -> "Phone"
        0x0100 -> "Computer"
        0x0700 -> "Wearable"
        else -> String.format("0x%04X", major)
    }

    private fun classifyUuid(uuid: String): String {
        val u = uuid.uppercase()
        return when {
            u.startsWith("0000110B") -> "A2DP Sink (Stereo Audio)"
            u.startsWith("0000110A") -> "A2DP Source"
            u.startsWith("0000110C") -> "AVRCP Target"
            u.startsWith("0000110E") -> "AVRCP Controller"
            u.startsWith("0000110F") -> "AVRCP Controller v1.4"
            u.startsWith("0000111E") -> "HFP Hands-Free (Calls + Battery)"
            u.startsWith("00001108") -> "HSP Headset"
            u.startsWith("00001101") -> "SPP / RFCOMM Serial"
            u.startsWith("00001200") -> "PnP Device ID"
            u.startsWith("0000180F") -> "BLE Battery Service"
            u.startsWith("0000180A") -> "BLE Device Info"
            u.contains("74EC2172-0BAD-4D01-8F77-997B2BE0722A") -> "Apple AAP (AirPods Control)"
            u.contains("AE00") -> "JieLi RCSP Control (Detected!)"
            u.contains("AE01") -> "JieLi RCSP Write"
            u.contains("AE02") -> "JieLi RCSP Notify"
            u.contains("FD00") -> "Vendor / JieLi OTA Candidate"
            u.contains("FE2C") -> "Google Fast Pair"
            else -> "Vendor / Custom"
        }
    }

    fun getVolumeInfo(): Map<String, Any?> {
        val am = context.getSystemService(Context.AUDIO_SERVICE) as AudioManager
        val current = am.getStreamVolume(AudioManager.STREAM_MUSIC)
        val max = am.getStreamMaxVolume(AudioManager.STREAM_MUSIC)
        return mapOf(
            "current" to current,
            "max" to max,
            "percent" to if (max > 0) ((current * 100f) / max).toInt() else 0,
            "isPlaying" to am.isMusicActive,
        )
    }

    fun setVolumePercent(percent: Int): Map<String, Any?> {
        val am = context.getSystemService(Context.AUDIO_SERVICE) as AudioManager
        val max = am.getStreamMaxVolume(AudioManager.STREAM_MUSIC)
        val target = ((percent.coerceIn(0, 100) / 100f) * max).toInt().coerceIn(0, max)
        runCatching { am.setStreamVolume(AudioManager.STREAM_MUSIC, target, 0) }
        return getVolumeInfo()
    }

    fun sendMediaCommand(command: String): Map<String, Any?> {
        val am = context.getSystemService(Context.AUDIO_SERVICE) as AudioManager
        val keyCode = when (command) {
            "play_pause" -> KeyEvent.KEYCODE_MEDIA_PLAY_PAUSE
            "next" -> KeyEvent.KEYCODE_MEDIA_NEXT
            "previous" -> KeyEvent.KEYCODE_MEDIA_PREVIOUS
            "stop" -> KeyEvent.KEYCODE_MEDIA_STOP
            else -> return getVolumeInfo()
        }
        val now = SystemClock.uptimeMillis()
        runCatching {
            am.dispatchMediaKeyEvent(KeyEvent(now, now, KeyEvent.ACTION_DOWN, keyCode, 0))
            am.dispatchMediaKeyEvent(KeyEvent(now, now + 20, KeyEvent.ACTION_UP, keyCode, 0))
        }
        mainHandler.postDelayed({ emitSnapshot() }, 200)
        return getVolumeInfo()
    }

    private val bleCallback = object : ScanCallback() {
        @SuppressLint("MissingPermission")
        override fun onScanResult(callbackType: Int, result: ScanResult) {
            val device = result.device ?: return
            val addr = device.address ?: return
            val rssi = result.rssi
            val name = result.scanRecord?.deviceName
                ?: runCatching { device.name }.getOrNull()
                ?: "BLE Device"

            val prevEma = smoothedRssi[addr]
            val ema = if (prevEma == null) rssi.toDouble() else (prevEma * 0.65 + rssi * 0.35)
            smoothedRssi[addr] = ema

            val record = result.scanRecord
            val serviceUuids = record?.serviceUuids?.map { it.uuid.toString().uppercase() }.orEmpty()
            val appleBytes = record?.getManufacturerSpecificData(AppleProximityParser.APPLE_COMPANY_ID)
            val applePacket = AppleProximityParser.parse(appleBytes)

            val mfgKeys = mutableListOf<String>()
            record?.manufacturerSpecificData?.let { arr ->
                for (i in 0 until arr.size()) {
                    mfgKeys.add(String.format("0x%04X", arr.keyAt(i)))
                }
            }

            if (applePacket != null) {
                val targetMac = T02StateStore.getTargetMac(context)
                val looksLikeTarget = targetMac.equals(addr, ignoreCase = true) ||
                    name.contains("inkax", ignoreCase = true) ||
                    name.contains("t02", ignoreCase = true) ||
                    rssi >= -68
                if (looksLikeTarget && (applePacket.leftBattery >= 0 || applePacket.rightBattery >= 0)) {
                    T02StateStore.updateBleBattery(
                        context,
                        applePacket.leftBattery,
                        applePacket.rightBattery,
                        applePacket.caseBattery,
                        applePacket.chargingLeft,
                        applePacket.chargingRight,
                        applePacket.chargingCase,
                    )
                    T02WidgetProvider.updateAll(context)
                    T02TileService.requestRefresh(context)
                }
                onEvent(
                    mapOf(
                        "event" to "apple_proximity",
                        "packet" to applePacket.toMap(addr, rssi),
                        "battery" to T02StateStore.getBatterySnapshot(context),
                    )
                )
            }

            val entry = mapOf(
                "address" to addr,
                "name" to name,
                "rssi" to rssi,
                "smoothedRssi" to ema,
                "connectable" to if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) result.isConnectable else true,
                "serviceUuids" to serviceUuids.map { mapOf("uuid" to it, "label" to classifyUuid(it)) },
                "manufacturerIds" to mfgKeys,
                "hasAppleProximity" to (applePacket != null),
                "applePacket" to applePacket?.toMap(addr, rssi),
                "hasJieLiRcsp" to serviceUuids.any { it.contains("AE00") || it.contains("FD00") },
                "lastSeenMs" to System.currentTimeMillis(),
            )
            seenBleDevices[addr] = entry

            onEvent(
                mapOf(
                    "event" to "ble_scan_result",
                    "device" to entry,
                )
            )
        }

        override fun onScanFailed(errorCode: Int) {
            isScanning = false
            onEvent(
                mapOf(
                    "event" to "ble_scan_error",
                    "errorCode" to errorCode,
                )
            )
        }
    }

    @SuppressLint("MissingPermission")
    fun startBleScan(durationMs: Long = 20000L): Boolean {
        val bt = adapter ?: return false
        if (!bt.isEnabled || !hasScanPermission()) return false
        val scanner = bt.bluetoothLeScanner ?: return false
        stopBleScan()
        seenBleDevices.clear()
        return runCatching {
            val settings = ScanSettings.Builder()
                .setScanMode(ScanSettings.SCAN_MODE_LOW_LATENCY)
                .build()
            scanner.startScan(null, settings, bleCallback)
            isScanning = true
            onEvent(mapOf("event" to "ble_scan_state", "scanning" to true))
            if (durationMs > 0) {
                mainHandler.postDelayed({ if (isScanning) stopBleScan() }, durationMs)
            }
            true
        }.getOrElse {
            isScanning = false
            false
        }
    }

    @SuppressLint("MissingPermission")
    fun stopBleScan() {
        if (!isScanning) return
        val scanner = adapter?.bluetoothLeScanner
        runCatching { scanner?.stopScan(bleCallback) }
        isScanning = false
        onEvent(mapOf("event" to "ble_scan_state", "scanning" to false))
    }

    @SuppressLint("MissingPermission")
    fun inspectGatt(address: String) {
        val bt = adapter ?: return
        if (!hasConnectPermission()) {
            onEvent(mapOf("event" to "gatt_error", "address" to address, "message" to "Missing BLUETOOTH_CONNECT"))
            return
        }
        closeGatt()
        val device = runCatching { bt.getRemoteDevice(address) }.getOrNull() ?: return
        onEvent(mapOf("event" to "gatt_state", "address" to address, "state" to "connecting"))

        activeGatt = device.connectGatt(context, false, object : BluetoothGattCallback() {
            override fun onConnectionStateChange(gatt: BluetoothGatt, status: Int, newState: Int) {
                if (newState == BluetoothProfile.STATE_CONNECTED) {
                    onEvent(mapOf("event" to "gatt_state", "address" to address, "state" to "discovering"))
                    gatt.discoverServices()
                } else if (newState == BluetoothProfile.STATE_DISCONNECTED) {
                    onEvent(mapOf("event" to "gatt_state", "address" to address, "state" to "disconnected"))
                }
            }

            override fun onServicesDiscovered(gatt: BluetoothGatt, status: Int) {
                val servicesOut = gatt.services.map { svc ->
                    val svcUuid = svc.uuid.toString().uppercase()
                    val chars = svc.characteristics.map { ch ->
                        val props = mutableListOf<String>()
                        val p = ch.properties
                        if ((p and BluetoothGattCharacteristic.PROPERTY_READ) != 0) props.add("READ")
                        if ((p and BluetoothGattCharacteristic.PROPERTY_WRITE) != 0) props.add("WRITE")
                        if ((p and BluetoothGattCharacteristic.PROPERTY_WRITE_NO_RESPONSE) != 0) props.add("WRITE_NR")
                        if ((p and BluetoothGattCharacteristic.PROPERTY_NOTIFY) != 0) props.add("NOTIFY")
                        if ((p and BluetoothGattCharacteristic.PROPERTY_INDICATE) != 0) props.add("INDICATE")
                        mapOf(
                            "uuid" to ch.uuid.toString().uppercase(),
                            "properties" to props,
                        )
                    }
                    mapOf(
                        "uuid" to svcUuid,
                        "label" to classifyUuid(svcUuid),
                        "characteristics" to chars,
                    )
                }

                // Attempt reading standard Battery Service (0x180F / 0x2A19) if present
                val batChar = gatt.getService(UUID.fromString("0000180F-0000-1000-8000-00805F9B34FB"))
                    ?.getCharacteristic(UUID.fromString("00002A19-0000-1000-8000-00805F9B34FB"))
                if (batChar != null) {
                    runCatching { gatt.readCharacteristic(batChar) }
                }

                onEvent(
                    mapOf(
                        "event" to "gatt_services",
                        "address" to address,
                        "services" to servicesOut,
                        "hasBatteryService" to servicesOut.any { (it["uuid"] as String).startsWith("0000180F") },
                        "hasJieLiRcsp" to servicesOut.any {
                            val u = it["uuid"] as String
                            u.contains("AE00") || u.contains("FD00")
                        },
                        "hasAppleAap" to servicesOut.any { (it["uuid"] as String).contains("74EC2172") },
                    )
                )
            }

            @Deprecated("Deprecated in API 33")
            override fun onCharacteristicRead(
                gatt: BluetoothGatt,
                characteristic: BluetoothGattCharacteristic,
                status: Int,
            ) {
                if (status == BluetoothGatt.GATT_SUCCESS &&
                    characteristic.uuid.toString().uppercase().startsWith("00002A19")
                ) {
                    val value = characteristic.value
                    if (value != null && value.isNotEmpty()) {
                        val level = value[0].toInt() and 0xFF
                        if (level in 0..100) {
                            T02StateStore.updatePrimaryBattery(context, level, "GATT 0x180F")
                            onEvent(
                                mapOf(
                                    "event" to "gatt_battery",
                                    "address" to address,
                                    "level" to level,
                                )
                            )
                        }
                    }
                }
            }
        }, BluetoothDevice.TRANSPORT_LE)
    }

    @SuppressLint("MissingPermission")
    fun closeGatt() {
        runCatching {
            activeGatt?.disconnect()
            activeGatt?.close()
        }
        activeGatt = null
    }

    @SuppressLint("MissingPermission")
    fun captureLastLocation(): Map<String, Any?>? {
        if (!hasLocationPermission()) return null
        val lm = context.getSystemService(Context.LOCATION_SERVICE) as LocationManager
        val providers = listOf(
            LocationManager.GPS_PROVIDER,
            LocationManager.NETWORK_PROVIDER,
            LocationManager.PASSIVE_PROVIDER,
        )
        var best: Location? = null
        for (p in providers) {
            val loc = runCatching { lm.getLastKnownLocation(p) }.getOrNull() ?: continue
            if (best == null || loc.time > best.time) best = loc
        }
        best ?: return T02StateStore.getLastLocation(context)
        val map = mapOf(
            "lat" to best.latitude,
            "lon" to best.longitude,
            "accuracy" to best.accuracy.toDouble(),
            "timestampMs" to best.time,
            "provider" to (best.provider ?: "unknown"),
        )
        T02StateStore.saveLastLocation(context, map)
        return map
    }

    fun openInMaps(lat: Double, lon: Double, label: String): Boolean {
        val uri = Uri.parse("geo:$lat,$lon?q=$lat,$lon(${Uri.encode(label)})")
        val intent = Intent(Intent.ACTION_VIEW, uri).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        return runCatching {
            context.startActivity(intent)
            true
        }.getOrDefault(false)
    }

    fun openBluetoothSettings(): Boolean {
        val intent = Intent(Settings.ACTION_BLUETOOTH_SETTINGS).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        return runCatching {
            context.startActivity(intent)
            true
        }.getOrDefault(false)
    }

    fun emitSnapshot() {
        onEvent(buildSnapshot())
    }

    fun buildSnapshot(): Map<String, Any?> {
        val paired = getPairedDevices()
        val connectedTarget = paired.firstOrNull {
            val mac = T02StateStore.getTargetMac(context)
            it["isConnected"] == true && (mac.isNotEmpty() && mac.equals(it["address"] as? String, ignoreCase = true))
        } ?: paired.firstOrNull { it["isConnected"] == true && it["isT02Candidate"] == true }
            ?: paired.firstOrNull { it["isConnected"] == true }

        if (connectedTarget != null) {
            val name = connectedTarget["name"] as? String ?: "Inkax T02"
            val bat = (connectedTarget["batteryLevel"] as? Int) ?: -1
            T02StateStore.setConnected(context, true, name)
            if (bat in 0..100) {
                T02StateStore.updatePrimaryBattery(context, bat, "HFP")
            }
        }

        return mapOf(
            "event" to "snapshot",
            "permissions" to getPermissionsStatus(),
            "pairedDevices" to paired,
            "connectedDevice" to connectedTarget,
            "battery" to T02StateStore.getBatterySnapshot(context),
            "volume" to getVolumeInfo(),
            "lastLocation" to T02StateStore.getLastLocation(context),
            "isScanning" to isScanning,
            "alias" to T02StateStore.getAlias(context),
            "targetMac" to T02StateStore.getTargetMac(context),
        )
    }

    fun dispose() {
        stopBleScan()
        closeGatt()
        val bt = adapter
        a2dpProxy?.let { runCatching { bt?.closeProfileProxy(BluetoothProfile.A2DP, it) } }
        hfpProxy?.let { runCatching { bt?.closeProfileProxy(BluetoothProfile.HEADSET, it) } }
        a2dpProxy = null
        hfpProxy = null
    }
}
