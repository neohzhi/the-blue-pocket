package com.thebluepocket.app.widget

import android.app.PendingIntent
import android.content.Context
import android.content.SharedPreferences
import android.net.Uri
import android.os.Build
import com.thebluepocket.app.MainActivity
import es.antonborri.home_widget.HomeWidgetLaunchIntent

/** PendingIntents the widget hands to the system. */
internal object BusWidgetIntents {
    /** Tapping the widget opens the Transit tab on the pinned route. */
    fun openApp(context: Context, data: SharedPreferences, hasPin: Boolean): PendingIntent {
        val routeId = data.getString(BusWidgetKeys.ROUTE_ID, "") ?: ""
        val launchUri = if (hasPin && routeId.isNotEmpty()) {
            Uri.parse("thebluepocket://openTransit").buildUpon()
                .appendQueryParameter("routeId", routeId)
                .build()
        } else {
            Uri.parse("thebluepocket://openTransit")
        }
        // Delegate to HomeWidgetLaunchIntent so Android 14/15 BAL opt-in flags are applied.
        return HomeWidgetLaunchIntent.getActivity(context, MainActivity::class.java, launchUri)
    }

    fun immutableUpdateFlags(): Int =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        } else {
            PendingIntent.FLAG_UPDATE_CURRENT
        }
}
