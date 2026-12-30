package com.inkax.t02studio.t02_studio

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/**
 * Restarts T02MonitorService after device reboot or app update if monitoring is enabled.
 */
class T02BootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val action = intent.action ?: return
        if (action == Intent.ACTION_BOOT_COMPLETED || action == Intent.ACTION_MY_PACKAGE_REPLACED) {
            if (T02StateStore.isMonitorEnabled(context)) {
                T02MonitorService.start(context)
            }
            T02WidgetProvider.updateAll(context)
        }
    }
}
