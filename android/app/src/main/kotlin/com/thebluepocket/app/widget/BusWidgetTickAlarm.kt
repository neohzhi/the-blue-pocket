package com.thebluepocket.app.widget

import android.app.AlarmManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.os.Build
import android.os.SystemClock
import android.util.Log

/**
 * The one-shot alarm that redraws the widget as time passes. [BusWidgetTickPlanner] decides
 * whether and when; this arms or cancels it. [provider] is the registered widget provider class,
 * which receives the alarm.
 */
internal object BusWidgetTickAlarm {
    private const val TAG = BusWidgetKeys.LOG_TAG
    private const val TICK_REQUEST_CODE = 9001

    /**
     * Arms, or cancels, the one alarm that redraws the widget; [BusWidgetTickPlanner] decides.
     * It is one-shot, so every render calls this again.
     */
    fun schedule(
        context: Context,
        provider: Class<out AppWidgetProvider>,
        widgetData: SharedPreferences? = null,
        nextTargetEpochMs: Long? = null,
    ) {
        try {
            val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return
            val plan = BusWidgetTickPlanner.plan(
                hasWidgets = currentWidgetIds(context, provider).isNotEmpty(),
                // Callers with no snapshot at hand assume ticking; the render that follows
                // corrects it within a minute.
                ticking = widgetData?.getString(BusWidgetKeys.SERVICE_ACTIVE, "true") != "false",
                nextTargetEpochMs = nextTargetEpochMs,
                nowEpochMs = System.currentTimeMillis(),
            )
            when (plan) {
                BusWidgetTickPlanner.Plan.Stop -> cancel(context, provider)
                is BusWidgetTickPlanner.Plan.Wake ->
                    setTickAlarm(alarmManager, context, provider, SystemClock.elapsedRealtime() + plan.delayMs)
            }
        } catch (e: Exception) {
            Log.e(TAG, "schedule: primary scheduling path failed, falling back to +60s", e)
            try {
                val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return
                setTickAlarm(alarmManager, context, provider, SystemClock.elapsedRealtime() + 60_000L)
            } catch (e2: Exception) {
                Log.e(TAG, "schedule: fallback scheduling also failed", e2)
            }
        }
    }

    /**
     * Fires at [triggerElapsed], exactly when the system allows it (always before
     * Android 12; after, the person grants "Alarms & reminders"). An inexact alarm may be batched
     * or held back for 10+ minutes, which leaves the countdown and the next stop out of date.
     *
     * ELAPSED_REALTIME, not _WAKEUP: it never wakes the device, so a minute tick costs nothing
     * while the screen is off, and an overdue one is delivered as soon as the device is awake.
     */
    private fun setTickAlarm(
        alarmManager: AlarmManager,
        context: Context,
        provider: Class<out AppWidgetProvider>,
        triggerElapsed: Long,
    ) {
        val pendingIntent = tickPendingIntent(context, provider)
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) {
            alarmManager.set(AlarmManager.ELAPSED_REALTIME, triggerElapsed, pendingIntent)
            return
        }
        if (canScheduleExact(alarmManager)) {
            try {
                alarmManager.setExactAndAllowWhileIdle(AlarmManager.ELAPSED_REALTIME, triggerElapsed, pendingIntent)
                return
            } catch (e: SecurityException) {
                // Revoked between the check and the call; fall back to a late tick over no tick.
                Log.w(TAG, "setTickAlarm: exact alarm refused, using an inexact one", e)
            }
        }
        alarmManager.setAndAllowWhileIdle(AlarmManager.ELAPSED_REALTIME, triggerElapsed, pendingIntent)
    }

    private fun canScheduleExact(alarmManager: AlarmManager): Boolean =
        Build.VERSION.SDK_INT < Build.VERSION_CODES.S || alarmManager.canScheduleExactAlarms()

    fun cancel(context: Context, provider: Class<out AppWidgetProvider>) {
        try {
            val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return
            alarmManager.cancel(tickPendingIntent(context, provider))
        } catch (e: Exception) {
            Log.e(TAG, "cancel: failed to cancel alarm", e)
        }
    }

    private fun currentWidgetIds(context: Context, provider: Class<out AppWidgetProvider>): IntArray {
        val component = ComponentName(context, provider)
        return AppWidgetManager.getInstance(context).getAppWidgetIds(component)
    }

    private fun tickPendingIntent(context: Context, provider: Class<out AppWidgetProvider>): PendingIntent {
        val intent = Intent(context, provider).apply {
            action = AppWidgetManager.ACTION_APPWIDGET_UPDATE
            putExtra(AppWidgetManager.EXTRA_APPWIDGET_IDS, currentWidgetIds(context, provider))
        }
        return PendingIntent.getBroadcast(context, TICK_REQUEST_CODE, intent, BusWidgetIntents.immutableUpdateFlags())
    }
}
