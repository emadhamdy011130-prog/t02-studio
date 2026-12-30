package com.inkax.t02studio.t02_studio

import android.Manifest
import android.annotation.SuppressLint
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.bluetooth.BluetoothA2dp
import android.bluetooth.BluetoothDevice
import android.bluetooth.BluetoothHeadset
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.PackageManager
import android.content.pm.ServiceInfo
import android.location.LocationManager
import android.media.audiofx.AudioEffect
import android.os.Build
import android.os.IBinder
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import android.provider.Settings
import androidx.core.app.NotificationCompat
import androidx.core.content.ContextCompat

/**
 * Foreground service that listens to real-time Bluetooth Classic connection events,
 * battery broadcasts, and audio effect sessions to trigger the AirPods-style pop-up,
 * update the home widget & Quick Settings tile, record GPS on disconnect, and send alerts.
 */
class T02MonitorService : Service() {

    companion object {
        const val CHANNEL_MONITOR = "t02_monitor"
        const val CHANNEL_ALERTS = "t02_alerts"
        const val CHANNEL_POPUP = "t02_popup"
        const val NOTIF_ID_MONITOR = 1001
        const val NOTIF_ID_ALERT = 1002
        const val NOTIF_ID_POPUP = 1003

        const val ACTION_START = "com.inkax.t02studio.START_MONITOR"
        const val ACTION_STOP = "com.inkax.t02studio.STOP_MONITOR"
        const val ACTION_TEST_POPUP = "com.inkax.t02studio.TEST_POPUP"

        var onAudioSessionChanged: ((Int) -> Unit)? = null
        var onBluetoothChanged: (() -> Unit)? = null

        fun start(context: Context) {
            val intent = Intent(context, T02MonitorService::class.java).setAction(ACTION_START)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                runCatching { context.startForegroundService(intent) }
            } else {
                runCatching { context.startService(intent) }
            }
        }

        fun stop(context: Context) {
            runCatching { context.stopService(Intent(context, T02MonitorService::class.java)) }
        }
    }

    private var receiverRegistered = false

    private val btReceiver = object : BroadcastReceiver() {
        @SuppressLint("MissingPermission")
        override fun onReceive(context: Context, intent: Intent) {
            val action = intent.action ?: return
            when (action) {
                BluetoothDevice.ACTION_ACL_CONNECTED -> {
                    val dev = extractDevice(intent) ?: return
                    val name = safeDeviceName(dev)
                    if (!matchesTarget(dev, name)) return
                    T02StateStore.setConnected(context, true, name)
                    val bat = readBatteryReflection(dev)
                    if (bat in 0..100) T02StateStore.updatePrimaryBattery(context, bat, "HFP")
                    T02StateStore.startSession(context, bat)
                    updateMonitorNotification()
                    T02WidgetProvider.updateAll(context)
                    T02TileService.requestRefresh(context)
                    onBluetoothChanged?.invoke()
                    if (T02StateStore.isAutoPopup(context)) {
                        triggerPopup(name, bat)
                    }
                }

                BluetoothDevice.ACTION_ACL_DISCONNECTED -> {
                    val dev = extractDevice(intent) ?: return
                    val name = safeDeviceName(dev)
                    if (!matchesTarget(dev, name)) return
                    val lastBat = T02StateStore.getPrimaryBattery(context)
                    T02StateStore.endSession(context, lastBat)
                    T02StateStore.setConnected(context, false, name)
                    recordLastLocation()
                    updateMonitorNotification()
                    T02WidgetProvider.updateAll(context)
                    T02TileService.requestRefresh(context)
                    onBluetoothChanged?.invoke()
                    if (T02StateStore.isDisconnectAlert(context)) {
                        vibrateAlert()
                        sendAlertNotification(
                            title = "$name disconnected",
                            body = "Last location saved in Find My Radar.",
                            tab = "find"
                        )
                    }
                }

                "android.bluetooth.device.action.BATTERY_LEVEL_CHANGED" -> {
                    val dev = extractDevice(intent) ?: return
                    val name = safeDeviceName(dev)
                    if (!matchesTarget(dev, name)) return
                    val level = intent.getIntExtra("android.bluetooth.device.extra.BATTERY_LEVEL", -1)
                    if (level in 0..100) {
                        T02StateStore.updatePrimaryBattery(context, level, "HFP")
                        updateMonitorNotification()
                        T02WidgetProvider.updateAll(context)
                        T02TileService.requestRefresh(context)
                        onBluetoothChanged?.invoke()
                        checkLowBattery(name, level)
                    }
                }

                BluetoothA2dp.ACTION_CONNECTION_STATE_CHANGED,
                BluetoothHeadset.ACTION_CONNECTION_STATE_CHANGED -> {
                    T02WidgetProvider.updateAll(context)
                    T02TileService.requestRefresh(context)
                    onBluetoothChanged?.invoke()
                }

                AudioEffect.ACTION_OPEN_AUDIO_EFFECT_CONTROL_SESSION -> {
                    val sessionId = intent.getIntExtra(AudioEffect.EXTRA_AUDIO_SESSION, 0)
                    if (sessionId != 0) onAudioSessionChanged?.invoke(sessionId)
                }

                AudioEffect.ACTION_CLOSE_AUDIO_EFFECT_CONTROL_SESSION -> {
                    onAudioSessionChanged?.invoke(0)
                }
            }
        }
    }

    override fun onCreate() {
        super.onCreate()
        createChannels()
        registerReceivers()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.action == ACTION_STOP) {
            stopForeground(STOP_FOREGROUND_REMOVE)
            stopSelf()
            return START_NOT_STICKY
        }

        val notif = buildMonitorNotification()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            val hasBtConnect = ContextCompat.checkSelfPermission(
                this,
                Manifest.permission.BLUETOOTH_CONNECT
            ) == PackageManager.PERMISSION_GRANTED
            if (hasBtConnect) {
                runCatching {
                    startForeground(
                        NOTIF_ID_MONITOR,
                        notif,
                        ServiceInfo.FOREGROUND_SERVICE_TYPE_CONNECTED_DEVICE
                    )
                }.onFailure {
                    // Gracefully stop rather than crash if OS denies FGS start
                    stopSelf()
                    return START_NOT_STICKY
                }
            } else {
                stopSelf()
                return START_NOT_STICKY
            }
        } else {
            runCatching { startForeground(NOTIF_ID_MONITOR, notif) }
        }

        if (intent?.action == ACTION_TEST_POPUP) {
            triggerPopup(T02StateStore.getAlias(this), T02StateStore.getPrimaryBattery(this))
        }

        return START_STICKY
    }

    override fun onDestroy() {
        if (receiverRegistered) {
            runCatching { unregisterReceiver(btReceiver) }
            receiverRegistered = false
        }
        super.onDestroy()
    }

    override fun onBind(intent: Intent?): IBinder? = null

    private fun registerReceivers() {
        if (receiverRegistered) return
        val filter = IntentFilter().apply {
            addAction(BluetoothDevice.ACTION_ACL_CONNECTED)
            addAction(BluetoothDevice.ACTION_ACL_DISCONNECTED)
            addAction("android.bluetooth.device.action.BATTERY_LEVEL_CHANGED")
            addAction(BluetoothA2dp.ACTION_CONNECTION_STATE_CHANGED)
            addAction(BluetoothHeadset.ACTION_CONNECTION_STATE_CHANGED)
            addAction(AudioEffect.ACTION_OPEN_AUDIO_EFFECT_CONTROL_SESSION)
            addAction(AudioEffect.ACTION_CLOSE_AUDIO_EFFECT_CONTROL_SESSION)
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            registerReceiver(btReceiver, filter, RECEIVER_EXPORTED)
        } else {
            registerReceiver(btReceiver, filter)
        }
        receiverRegistered = true
    }

    private fun createChannels() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager

        nm.createNotificationChannel(
            NotificationChannel(
                CHANNEL_MONITOR,
                "T02 Live Monitor",
                NotificationManager.IMPORTANCE_LOW
            ).apply {
                description = "Persistent status for Inkax T02 connection & battery"
                setShowBadge(false)
            }
        )

        nm.createNotificationChannel(
            NotificationChannel(
                CHANNEL_ALERTS,
                "T02 Smart Alerts",
                NotificationManager.IMPORTANCE_HIGH
            ).apply {
                description = "Low battery & disconnect alerts"
                enableVibration(true)
            }
        )

        nm.createNotificationChannel(
            NotificationChannel(
                CHANNEL_POPUP,
                "T02 Pop-up Card",
                NotificationManager.IMPORTANCE_HIGH
            ).apply {
                description = "Shows the connection card when earbuds connect"
                setShowBadge(false)
            }
        )
    }

    private fun buildMonitorNotification(): Notification {
        val openIntent = Intent(this, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP
        }
        val openPi = PendingIntent.getActivity(
            this, 0, openIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val connected = T02StateStore.isConnected(this)
        val alias = T02StateStore.getAlias(this)
        val bat = T02StateStore.getPrimaryBattery(this)
        val text = when {
            connected && bat in 0..100 -> "Connected • Battery $bat% (${T02StateStore.getBatterySource(this)})"
            connected -> "Connected • Listening for battery data"
            else -> "Ready • Monitoring for Inkax T02"
        }

        return NotificationCompat.Builder(this, CHANNEL_MONITOR)
            .setSmallIcon(R.drawable.ic_stat_t02)
            .setContentTitle(alias)
            .setContentText(text)
            .setOngoing(true)
            .setSilent(true)
            .setColor(0xFF00E5B0.toInt())
            .setContentIntent(openPi)
            .build()
    }

    private fun updateMonitorNotification() {
        val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        nm.notify(NOTIF_ID_MONITOR, buildMonitorNotification())
    }

    private fun checkLowBattery(name: String, level: Int) {
        val threshold = T02StateStore.getLowBatteryThreshold(this)
        if (level <= threshold && !T02StateStore.isLowBatteryNotified(this)) {
            T02StateStore.setLowBatteryNotified(this, true)
            vibrateAlert()
            sendAlertNotification(
                title = "$name battery low ($level%)",
                body = "Place earbuds in the charging case soon.",
                tab = "home"
            )
        } else if (level > threshold + 5) {
            T02StateStore.setLowBatteryNotified(this, false)
        }
    }

    private fun sendAlertNotification(title: String, body: String, tab: String) {
        val openIntent = Intent(this, MainActivity::class.java).apply {
            putExtra("open_tab", tab)
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP
        }
        val pi = PendingIntent.getActivity(
            this, tab.hashCode(), openIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        val n = NotificationCompat.Builder(this, CHANNEL_ALERTS)
            .setSmallIcon(R.drawable.ic_stat_t02)
            .setContentTitle(title)
            .setContentText(body)
            .setAutoCancel(true)
            .setColor(0xFFFF5C6C.toInt())
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setContentIntent(pi)
            .build()
        nm.notify(NOTIF_ID_ALERT, n)
    }

    private fun triggerPopup(name: String, battery: Int) {
        val popupIntent = Intent(this, PopupActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            putExtra("device_name", name)
            putExtra("battery", battery)
        }

        if (Settings.canDrawOverlays(this)) {
            runCatching {
                startActivity(popupIntent)
                return
            }
        }

        // Android 10+ safe fallback: high-priority notification with full-screen intent
        val pi = PendingIntent.getActivity(
            this, 42, popupIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        val batText = if (battery in 0..100) "Battery $battery%" else "Connected"
        val n = NotificationCompat.Builder(this, CHANNEL_POPUP)
            .setSmallIcon(R.drawable.ic_stat_t02)
            .setContentTitle(T02StateStore.getAlias(this))
            .setContentText("$batText — tap to open connection card")
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setAutoCancel(true)
            .setFullScreenIntent(pi, true)
            .setContentIntent(pi)
            .setColor(0xFF00E5B0.toInt())
            .build()
        nm.notify(NOTIF_ID_POPUP, n)
    }

    @SuppressLint("MissingPermission")
    private fun recordLastLocation() {
        val hasLoc = ContextCompat.checkSelfPermission(this, Manifest.permission.ACCESS_FINE_LOCATION) ==
            PackageManager.PERMISSION_GRANTED ||
            ContextCompat.checkSelfPermission(this, Manifest.permission.ACCESS_COARSE_LOCATION) ==
            PackageManager.PERMISSION_GRANTED
        if (!hasLoc) return
        val lm = getSystemService(Context.LOCATION_SERVICE) as LocationManager
        val providers = listOf(
            LocationManager.GPS_PROVIDER,
            LocationManager.NETWORK_PROVIDER,
            LocationManager.PASSIVE_PROVIDER
        )
        val best = providers.mapNotNull { runCatching { lm.getLastKnownLocation(it) }.getOrNull() }
            .maxByOrNull { it.time } ?: return
        T02StateStore.saveLastLocation(
            this,
            mapOf(
                "lat" to best.latitude,
                "lon" to best.longitude,
                "accuracy" to best.accuracy.toDouble(),
                "timestampMs" to best.time,
                "provider" to (best.provider ?: "gps")
            )
        )
    }

    private fun vibrateAlert() {
        runCatching {
            val vib = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                (getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as VibratorManager).defaultVibrator
            } else {
                @Suppress("DEPRECATION")
                getSystemService(Context.VIBRATOR_SERVICE) as Vibrator
            }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                vib.vibrate(VibrationEffect.createWaveform(longArrayOf(0, 140, 80, 180), -1))
            } else {
                @Suppress("DEPRECATION")
                vib.vibrate(250)
            }
        }
    }

    private fun extractDevice(intent: Intent): BluetoothDevice? {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            intent.getParcelableExtra(BluetoothDevice.EXTRA_DEVICE, BluetoothDevice::class.java)
        } else {
            @Suppress("DEPRECATION")
            intent.getParcelableExtra(BluetoothDevice.EXTRA_DEVICE)
        }
    }

    @SuppressLint("MissingPermission")
    private fun safeDeviceName(dev: BluetoothDevice): String =
        runCatching { dev.name }.getOrNull() ?: "Inkax T02"

    private fun matchesTarget(dev: BluetoothDevice, name: String): Boolean {
        val targetMac = T02StateStore.getTargetMac(this)
        if (targetMac.isNotBlank()) return targetMac.equals(dev.address, ignoreCase = true)
        return name.contains("inkax", ignoreCase = true) ||
            name.contains("t02", ignoreCase = true) ||
            name.contains("airpod", ignoreCase = true)
    }

    private fun readBatteryReflection(dev: BluetoothDevice): Int {
        return runCatching {
            val m = dev.javaClass.getMethod("getBatteryLevel")
            (m.invoke(dev) as? Int)?.takeIf { it in 0..100 } ?: -1
        }.getOrDefault(-1)
    }
}
