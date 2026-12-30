package com.inkax.t02studio.t02_studio

import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.os.Build
import android.service.quicksettings.Tile
import android.service.quicksettings.TileService

/**
 * Android Quick Settings Tile showing Inkax T02 connection & battery at a glance.
 * Tapping launches the AirPods-style pop-up card or opens T02 Studio.
 */
class T02TileService : TileService() {

    companion object {
        fun requestRefresh(context: Context) {
            runCatching {
                requestListeningState(
                    context,
                    ComponentName(context, T02TileService::class.java)
                )
            }
        }
    }

    override fun onStartListening() {
        super.onStartListening()
        refreshTile()
    }

    override fun onClick() {
        super.onClick()
        val intent = Intent(this, PopupActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            runCatching {
                startActivityAndCollapse(
                    android.app.PendingIntent.getActivity(
                        this, 55, intent,
                        android.app.PendingIntent.FLAG_UPDATE_CURRENT or android.app.PendingIntent.FLAG_IMMUTABLE
                    )
                )
            }
        } else {
            @Suppress("DEPRECATION")
            runCatching { startActivityAndCollapse(intent) }
        }
    }

    private fun refreshTile() {
        val tile = qsTile ?: return
        val connected = T02StateStore.isConnected(this)
        val bat = T02StateStore.getPrimaryBattery(this)
        tile.label = T02StateStore.getAlias(this)
        tile.state = if (connected) Tile.STATE_ACTIVE else Tile.STATE_INACTIVE
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            tile.subtitle = when {
                connected && bat in 0..100 -> "$bat% • Connected"
                connected -> "Connected"
                else -> "Tap for card"
            }
        }
        tile.updateTile()
    }
}
