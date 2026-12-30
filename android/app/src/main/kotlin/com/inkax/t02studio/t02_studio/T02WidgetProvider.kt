package com.inkax.t02studio.t02_studio

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.widget.RemoteViews

/**
 * Home Screen widget showing live Inkax T02 connection status, battery percentage bar,
 * and quick action buttons (EQ, Find, Pop-up Card).
 */
class T02WidgetProvider : AppWidgetProvider() {

    companion object {
        const val ACTION_REFRESH = "com.inkax.t02studio.WIDGET_REFRESH"

        fun updateAll(context: Context) {
            val mgr = AppWidgetManager.getInstance(context)
            val ids = mgr.getAppWidgetIds(ComponentName(context, T02WidgetProvider::class.java))
            if (ids.isEmpty()) return
            for (id in ids) {
                updateWidget(context, mgr, id)
            }
        }

        private fun updateWidget(context: Context, mgr: AppWidgetManager, widgetId: Int) {
            val views = RemoteViews(context.packageName, R.layout.t02_widget)
            val alias = T02StateStore.getAlias(context)
            val connected = T02StateStore.isConnected(context)
            val bat = T02StateStore.getPrimaryBattery(context)
            val left = T02StateStore.getLeftBattery(context)
            val right = T02StateStore.getRightBattery(context)
            val source = T02StateStore.getBatterySource(context)

            views.setTextViewText(R.id.widget_title, alias)
            views.setTextViewText(
                R.id.widget_battery_text,
                if (bat in 0..100) "$bat%" else "--%"
            )
            views.setProgressBar(
                R.id.widget_battery_bar,
                100,
                if (bat in 0..100) bat else 0,
                false
            )
            val statusText = when {
                connected && left in 0..100 && right in 0..100 ->
                    "Connected • L $left%  R $right%"
                connected && bat in 0..100 ->
                    "Connected • $source"
                connected -> "Connected"
                else -> "Disconnected • Tap to open"
            }
            views.setTextViewText(R.id.widget_status, statusText)

            views.setOnClickPendingIntent(
                R.id.widget_root,
                openTabPendingIntent(context, "home", 10)
            )
            views.setOnClickPendingIntent(
                R.id.widget_btn_eq,
                openTabPendingIntent(context, "sound", 11)
            )
            views.setOnClickPendingIntent(
                R.id.widget_btn_find,
                openTabPendingIntent(context, "find", 12)
            )
            val popupIntent = Intent(context, PopupActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            }
            views.setOnClickPendingIntent(
                R.id.widget_btn_popup,
                PendingIntent.getActivity(
                    context, 13, popupIntent,
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
                )
            )

            mgr.updateAppWidget(widgetId, views)
        }

        private fun openTabPendingIntent(context: Context, tab: String, code: Int): PendingIntent {
            val intent = Intent(context, MainActivity::class.java).apply {
                putExtra("open_tab", tab)
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP
            }
            return PendingIntent.getActivity(
                context, code, intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
        }
    }

    override fun onUpdate(context: Context, appWidgetManager: AppWidgetManager, appWidgetIds: IntArray) {
        for (id in appWidgetIds) {
            updateWidget(context, appWidgetManager, id)
        }
    }

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        if (intent.action == ACTION_REFRESH) {
            updateAll(context)
        }
    }
}
