package com.inkax.t02studio.t02_studio

import android.content.Context
import android.content.SharedPreferences
import org.json.JSONArray
import org.json.JSONObject

/**
 * SharedPreferences-backed persistence shared between MainActivity,
 * T02MonitorService, PopupActivity, T02WidgetProvider, and T02TileService.
 */
object T02StateStore {
    private const val PREFS = "t02_studio_prefs"

    private const val KEY_APP_STATE_JSON = "app_state_json"
    private const val KEY_EQ_STATE_JSON = "eq_state_json"
    private const val KEY_ALIAS = "device_alias"
    private const val KEY_TARGET_MAC = "target_mac"
    private const val KEY_CONNECTED = "connected"
    private const val KEY_DEVICE_NAME = "device_name"
    private const val KEY_BATTERY_PRIMARY = "battery_primary"
    private const val KEY_BATTERY_LEFT = "battery_left"
    private const val KEY_BATTERY_RIGHT = "battery_right"
    private const val KEY_BATTERY_CASE = "battery_case"
    private const val KEY_CHARGING_LEFT = "charging_left"
    private const val KEY_CHARGING_RIGHT = "charging_right"
    private const val KEY_CHARGING_CASE = "charging_case"
    private const val KEY_BATTERY_SOURCE = "battery_source"
    private const val KEY_AUTO_POPUP = "auto_popup"
    private const val KEY_POPUP_DARK = "popup_dark"
    private const val KEY_MONITOR_ENABLED = "monitor_enabled"
    private const val KEY_DISCONNECT_ALERT = "disconnect_alert"
    private const val KEY_LOW_BATTERY_THRESHOLD = "low_battery_threshold"
    private const val KEY_LOW_BATTERY_NOTIFIED = "low_battery_notified"
    private const val KEY_LAST_SESSION_START = "last_session_start"
    private const val KEY_LAST_LOC_JSON = "last_location_json"
    private const val KEY_USAGE_JSON = "usage_sessions_json"

    private fun prefs(context: Context): SharedPreferences =
        context.applicationContext.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

    fun saveAppStateJson(context: Context, json: String) {
        prefs(context).edit().putString(KEY_APP_STATE_JSON, json).apply()
        runCatching {
            val obj = JSONObject(json)
            val edit = prefs(context).edit()
            if (obj.has("alias")) edit.putString(KEY_ALIAS, obj.optString("alias", "Inkax T02"))
            if (obj.has("targetMac")) edit.putString(KEY_TARGET_MAC, obj.optString("targetMac", ""))
            if (obj.has("autoPopup")) edit.putBoolean(KEY_AUTO_POPUP, obj.optBoolean("autoPopup", true))
            if (obj.has("popupDark")) edit.putBoolean(KEY_POPUP_DARK, obj.optBoolean("popupDark", true))
            if (obj.has("monitorEnabled")) edit.putBoolean(KEY_MONITOR_ENABLED, obj.optBoolean("monitorEnabled", true))
            if (obj.has("disconnectAlert")) edit.putBoolean(KEY_DISCONNECT_ALERT, obj.optBoolean("disconnectAlert", true))
            if (obj.has("lowBatteryThreshold")) {
                edit.putInt(KEY_LOW_BATTERY_THRESHOLD, obj.optInt("lowBatteryThreshold", 20))
            }
            edit.apply()
        }
    }

    fun getAppStateJson(context: Context): String? =
        prefs(context).getString(KEY_APP_STATE_JSON, null)

    fun saveEqStateJson(context: Context, json: String) {
        prefs(context).edit().putString(KEY_EQ_STATE_JSON, json).apply()
    }

    fun getEqStateJson(context: Context): String? =
        prefs(context).getString(KEY_EQ_STATE_JSON, null)

    fun getAlias(context: Context): String =
        prefs(context).getString(KEY_ALIAS, null)?.takeIf { it.isNotBlank() } ?: "Inkax T02"

    fun setAlias(context: Context, alias: String) {
        prefs(context).edit().putString(KEY_ALIAS, alias.ifBlank { "Inkax T02" }).apply()
    }

    fun getTargetMac(context: Context): String =
        prefs(context).getString(KEY_TARGET_MAC, "") ?: ""

    fun setTargetMac(context: Context, mac: String) {
        prefs(context).edit().putString(KEY_TARGET_MAC, mac).apply()
    }

    fun isConnected(context: Context): Boolean = prefs(context).getBoolean(KEY_CONNECTED, false)

    fun setConnected(context: Context, connected: Boolean, deviceName: String? = null) {
        val edit = prefs(context).edit().putBoolean(KEY_CONNECTED, connected)
        if (!deviceName.isNullOrBlank()) edit.putString(KEY_DEVICE_NAME, deviceName)
        if (!connected) {
            edit.putBoolean(KEY_LOW_BATTERY_NOTIFIED, false)
        }
        edit.apply()
    }

    fun getDeviceName(context: Context): String =
        prefs(context).getString(KEY_DEVICE_NAME, "Inkax T02") ?: "Inkax T02"

    fun updatePrimaryBattery(context: Context, level: Int, source: String = "HFP") {
        if (level in 0..100) {
            prefs(context).edit()
                .putInt(KEY_BATTERY_PRIMARY, level)
                .putString(KEY_BATTERY_SOURCE, source)
                .apply()
        }
    }

    fun updateBleBattery(
        context: Context,
        left: Int,
        right: Int,
        caseLevel: Int,
        chargingLeft: Boolean,
        chargingRight: Boolean,
        chargingCase: Boolean,
    ) {
        val edit = prefs(context).edit()
        edit.putInt(KEY_BATTERY_LEFT, left)
        edit.putInt(KEY_BATTERY_RIGHT, right)
        edit.putInt(KEY_BATTERY_CASE, caseLevel)
        edit.putBoolean(KEY_CHARGING_LEFT, chargingLeft)
        edit.putBoolean(KEY_CHARGING_RIGHT, chargingRight)
        edit.putBoolean(KEY_CHARGING_CASE, chargingCase)
        if (left in 0..100 || right in 0..100) {
            val primary = listOf(left, right).filter { it in 0..100 }.minOrNull() ?: -1
            if (primary in 0..100) {
                edit.putInt(KEY_BATTERY_PRIMARY, primary)
                edit.putString(KEY_BATTERY_SOURCE, "BLE 0x004C")
            }
        }
        edit.apply()
    }

    fun getBatterySnapshot(context: Context): Map<String, Any?> {
        val p = prefs(context)
        return mapOf(
            "primary" to p.getInt(KEY_BATTERY_PRIMARY, -1),
            "left" to p.getInt(KEY_BATTERY_LEFT, -1),
            "right" to p.getInt(KEY_BATTERY_RIGHT, -1),
            "case" to p.getInt(KEY_BATTERY_CASE, -1),
            "chargingLeft" to p.getBoolean(KEY_CHARGING_LEFT, false),
            "chargingRight" to p.getBoolean(KEY_CHARGING_RIGHT, false),
            "chargingCase" to p.getBoolean(KEY_CHARGING_CASE, false),
            "source" to (p.getString(KEY_BATTERY_SOURCE, "none") ?: "none"),
        )
    }

    fun getPrimaryBattery(context: Context): Int = prefs(context).getInt(KEY_BATTERY_PRIMARY, -1)
    fun getLeftBattery(context: Context): Int = prefs(context).getInt(KEY_BATTERY_LEFT, -1)
    fun getRightBattery(context: Context): Int = prefs(context).getInt(KEY_BATTERY_RIGHT, -1)
    fun getCaseBattery(context: Context): Int = prefs(context).getInt(KEY_BATTERY_CASE, -1)
    fun isChargingLeft(context: Context): Boolean = prefs(context).getBoolean(KEY_CHARGING_LEFT, false)
    fun isChargingRight(context: Context): Boolean = prefs(context).getBoolean(KEY_CHARGING_RIGHT, false)
    fun isChargingCase(context: Context): Boolean = prefs(context).getBoolean(KEY_CHARGING_CASE, false)
    fun getBatterySource(context: Context): String = prefs(context).getString(KEY_BATTERY_SOURCE, "none") ?: "none"

    fun isAutoPopup(context: Context): Boolean = prefs(context).getBoolean(KEY_AUTO_POPUP, true)
    fun isPopupDark(context: Context): Boolean = prefs(context).getBoolean(KEY_POPUP_DARK, true)
    fun isMonitorEnabled(context: Context): Boolean = prefs(context).getBoolean(KEY_MONITOR_ENABLED, true)
    fun isDisconnectAlert(context: Context): Boolean = prefs(context).getBoolean(KEY_DISCONNECT_ALERT, true)
    fun getLowBatteryThreshold(context: Context): Int = prefs(context).getInt(KEY_LOW_BATTERY_THRESHOLD, 20)
    fun isLowBatteryNotified(context: Context): Boolean = prefs(context).getBoolean(KEY_LOW_BATTERY_NOTIFIED, false)
    fun setLowBatteryNotified(context: Context, notified: Boolean) {
        prefs(context).edit().putBoolean(KEY_LOW_BATTERY_NOTIFIED, notified).apply()
    }

    fun saveLastLocation(context: Context, map: Map<String, Any?>) {
        val obj = JSONObject()
        map.forEach { (k, v) -> obj.put(k, v) }
        prefs(context).edit().putString(KEY_LAST_LOC_JSON, obj.toString()).apply()
    }

    fun getLastLocation(context: Context): Map<String, Any?>? {
        val raw = prefs(context).getString(KEY_LAST_LOC_JSON, null) ?: return null
        return runCatching {
            val obj = JSONObject(raw)
            mapOf(
                "lat" to obj.optDouble("lat"),
                "lon" to obj.optDouble("lon"),
                "accuracy" to obj.optDouble("accuracy"),
                "timestampMs" to obj.optLong("timestampMs"),
                "provider" to obj.optString("provider", "gps"),
            )
        }.getOrNull()
    }

    fun startSession(context: Context, batteryStart: Int) {
        val now = System.currentTimeMillis()
        prefs(context).edit()
            .putLong(KEY_LAST_SESSION_START, now)
            .putInt("last_session_battery_start", batteryStart)
            .apply()
    }

    fun endSession(context: Context, batteryEnd: Int) {
        val p = prefs(context)
        val start = p.getLong(KEY_LAST_SESSION_START, 0L)
        if (start <= 0L) return
        val end = System.currentTimeMillis()
        val durationSec = ((end - start) / 1000L).coerceAtLeast(0L)
        p.edit().remove(KEY_LAST_SESSION_START).apply()
        if (durationSec < 10) return

        val startBat = p.getInt("last_session_battery_start", -1)
        val arr = runCatching {
            JSONArray(p.getString(KEY_USAGE_JSON, "[]") ?: "[]")
        }.getOrElse { JSONArray() }

        val entry = JSONObject().apply {
            put("startMs", start)
            put("endMs", end)
            put("durationSec", durationSec)
            put("batteryStart", startBat)
            put("batteryEnd", batteryEnd)
        }
        arr.put(entry)
        // Keep last 80 sessions
        val trimmed = JSONArray()
        val from = (arr.length() - 80).coerceAtLeast(0)
        for (i in from until arr.length()) {
            trimmed.put(arr.get(i))
        }
        p.edit().putString(KEY_USAGE_JSON, trimmed.toString()).apply()
    }

    fun getUsageSessionsJson(context: Context): String =
        prefs(context).getString(KEY_USAGE_JSON, "[]") ?: "[]"

    fun clearUsageSessions(context: Context) {
        prefs(context).edit().putString(KEY_USAGE_JSON, "[]").apply()
    }
}
