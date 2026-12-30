package com.inkax.t02studio.t02_studio

import android.Manifest
import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import android.provider.Settings
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * MainActivity bridging Flutter UI to native Android Bluetooth, AudioEngine,
 * Foreground Monitor Service, Home Widget, Quick Settings Tile, and Pop-up Activity.
 */
class MainActivity : FlutterActivity() {

    companion object {
        private const val METHOD_CHANNEL = "com.inkax.t02studio/methods"
        private const val EVENT_CHANNEL = "com.inkax.t02studio/events"
        private const val REQ_PERMISSIONS = 4021
    }

    private lateinit var audioEngine: AudioEngine
    private lateinit var btController: BluetoothController
    private var eventSink: EventChannel.EventSink? = null
    private var pendingTab: String? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        audioEngine = AudioEngine(applicationContext)
        btController = BluetoothController(applicationContext) { event ->
            emitEvent(event)
        }

        T02MonitorService.onAudioSessionChanged = { sessionId ->
            runOnUiThread {
                audioEngine.attachToSession(sessionId)
                emitEvent(mapOf("event" to "audio_status", "audio" to audioEngine.getStatus()))
            }
        }
        T02MonitorService.onBluetoothChanged = {
            runOnUiThread {
                emitEvent(btController.buildSnapshot())
            }
        }

        pendingTab = intent?.getStringExtra("open_tab")

        EventChannel(flutterEngine.dartExecutor.binaryMessenger, EVENT_CHANNEL)
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    eventSink = events
                    emitEvent(btController.buildSnapshot())
                    emitEvent(mapOf("event" to "audio_status", "audio" to audioEngine.getStatus()))
                    pendingTab?.let {
                        emitEvent(mapOf("event" to "open_tab", "tab" to it))
                        pendingTab = null
                    }
                }

                override fun onCancel(arguments: Any?) {
                    eventSink = null
                }
            })

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, METHOD_CHANNEL)
            .setMethodCallHandler { call, result -> handleCall(call, result) }

        if (T02StateStore.isMonitorEnabled(this) && btController.hasConnectPermission()) {
            T02MonitorService.start(this)
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        intent.getStringExtra("open_tab")?.let { tab ->
            emitEvent(mapOf("event" to "open_tab", "tab" to tab))
        }
    }

    override fun onResume() {
        super.onResume()
        if (::btController.isInitialized) {
            btController.initProxies()
            emitEvent(btController.buildSnapshot())
        }
    }

    override fun onDestroy() {
        T02MonitorService.onAudioSessionChanged = null
        T02MonitorService.onBluetoothChanged = null
        if (::audioEngine.isInitialized) audioEngine.dispose()
        if (::btController.isInitialized) btController.dispose()
        super.onDestroy()
    }

    private fun emitEvent(payload: Map<String, Any?>) {
        runOnUiThread {
            runCatching { eventSink?.success(payload) }
        }
    }

    private fun handleCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "getSnapshot" -> result.success(btController.buildSnapshot())
            "getAudioStatus" -> result.success(audioEngine.getStatus())
            "getAppState" -> result.success(T02StateStore.getAppStateJson(this))
            "saveAppState" -> {
                val json = call.argument<String>("json") ?: "{}"
                T02StateStore.saveAppStateJson(this, json)
                T02WidgetProvider.updateAll(this)
                T02TileService.requestRefresh(this)
                result.success(true)
            }
            "getUsageSessions" -> result.success(T02StateStore.getUsageSessionsJson(this))
            "clearUsageSessions" -> {
                T02StateStore.clearUsageSessions(this)
                result.success(true)
            }
            "setAlias" -> {
                val alias = call.argument<String>("alias") ?: "Inkax T02"
                T02StateStore.setAlias(this, alias)
                T02WidgetProvider.updateAll(this)
                T02TileService.requestRefresh(this)
                result.success(true)
            }
            "setTargetMac" -> {
                val mac = call.argument<String>("mac") ?: ""
                T02StateStore.setTargetMac(this, mac)
                emitEvent(btController.buildSnapshot())
                result.success(true)
            }
            "requestPermissions" -> {
                requestNeededPermissions()
                result.success(btController.getPermissionsStatus())
            }
            "openOverlaySettings" -> {
                val intent = Intent(
                    Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                    Uri.parse("package:$packageName")
                )
                runCatching { startActivity(intent) }
                result.success(true)
            }
            "isIgnoringBatteryOptimizations" -> {
                val pm = getSystemService(Context.POWER_SERVICE) as PowerManager
                result.success(pm.isIgnoringBatteryOptimizations(packageName))
            }
            "requestIgnoreBatteryOptimizations" -> {
                val intent = Intent(
                    Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS,
                    Uri.parse("package:$packageName")
                )
                runCatching { startActivity(intent) }
                result.success(true)
            }
            "openBluetoothSettings" -> result.success(btController.openBluetoothSettings())
            "setMonitorEnabled" -> {
                val enabled = call.argument<Boolean>("enabled") ?: true
                if (enabled && btController.hasConnectPermission()) {
                    T02MonitorService.start(this)
                } else {
                    T02MonitorService.stop(this)
                }
                result.success(true)
            }
            "showPopup" -> {
                val demo = call.argument<Boolean>("demo") ?: false
                val alias = call.argument<String>("alias")
                val intent = Intent(this, PopupActivity::class.java).apply {
                    putExtra("demo_mode", demo)
                    if (!alias.isNullOrBlank()) putExtra("alias", alias)
                }
                runCatching { startActivity(intent) }
                result.success(true)
            }
            "pinWidget" -> {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    val mgr = getSystemService(AppWidgetManager::class.java)
                    val provider = ComponentName(this, T02WidgetProvider::class.java)
                    val ok = mgr.isRequestPinAppWidgetSupported &&
                        mgr.requestPinAppWidget(provider, null, null)
                    result.success(ok)
                } else {
                    result.success(false)
                }
            }
            "updateAudio" -> {
                @Suppress("UNCHECKED_CAST")
                val args = call.arguments as? Map<String, Any?> ?: emptyMap()
                result.success(audioEngine.updateState(args))
            }
            "reattachAudio" -> {
                audioEngine.attachToSession(0)
                result.success(audioEngine.getStatus())
            }
            "playTone" -> {
                val mode = call.argument<String>("mode") ?: "test_stereo"
                val safeRamp = call.argument<Boolean>("safeRamp") ?: true
                val maxVolume = call.argument<Boolean>("maxVolume") ?: false
                audioEngine.playTone(mode, safeRamp, maxVolume)
                result.success(true)
            }
            "stopTone" -> {
                audioEngine.stopTone()
                result.success(true)
            }
            "setVolumePercent" -> {
                val pct = call.argument<Int>("percent") ?: 50
                result.success(btController.setVolumePercent(pct))
            }
            "sendMediaCommand" -> {
                val cmd = call.argument<String>("command") ?: "play_pause"
                result.success(btController.sendMediaCommand(cmd))
            }
            "startBleScan" -> {
                val durationMs = (call.argument<Number>("durationMs")?.toLong()) ?: 20000L
                result.success(btController.startBleScan(durationMs))
            }
            "stopBleScan" -> {
                btController.stopBleScan()
                result.success(true)
            }
            "inspectGatt" -> {
                val addr = call.argument<String>("address") ?: ""
                if (addr.isNotBlank()) btController.inspectGatt(addr)
                result.success(true)
            }
            "closeGatt" -> {
                btController.closeGatt()
                result.success(true)
            }
            "captureLastLocation" -> {
                result.success(btController.captureLastLocation())
            }
            "openInMaps" -> {
                val lat = call.argument<Double>("lat") ?: 0.0
                val lon = call.argument<Double>("lon") ?: 0.0
                val label = call.argument<String>("label") ?: "Inkax T02"
                result.success(btController.openInMaps(lat, lon, label))
            }
            "getDeviceInfo" -> {
                result.success(
                    mapOf(
                        "manufacturer" to Build.MANUFACTURER,
                        "model" to Build.MODEL,
                        "androidVersion" to Build.VERSION.RELEASE,
                        "sdkInt" to Build.VERSION.SDK_INT,
                    )
                )
            }
            else -> result.notImplemented()
        }
    }

    private fun requestNeededPermissions() {
        val perms = mutableListOf<String>()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            perms.add(Manifest.permission.BLUETOOTH_CONNECT)
            perms.add(Manifest.permission.BLUETOOTH_SCAN)
        }
        perms.add(Manifest.permission.ACCESS_FINE_LOCATION)
        perms.add(Manifest.permission.ACCESS_COARSE_LOCATION)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            perms.add(Manifest.permission.POST_NOTIFICATIONS)
        }
        val missing = perms.filter {
            ContextCompat.checkSelfPermission(this, it) != PackageManager.PERMISSION_GRANTED
        }
        if (missing.isNotEmpty()) {
            ActivityCompat.requestPermissions(this, missing.toTypedArray(), REQ_PERMISSIONS)
        }
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == REQ_PERMISSIONS) {
            btController.initProxies()
            if (T02StateStore.isMonitorEnabled(this) && btController.hasConnectPermission()) {
                T02MonitorService.start(this)
            }
            emitEvent(btController.buildSnapshot())
        }
    }
}
