package com.thebluepocket.app

import android.app.AlarmManager
import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.os.Build
import android.os.Bundle
import android.util.Log
import android.util.SizeF
import android.widget.RemoteViews
import androidx.work.WorkManager
import com.thebluepocket.app.widget.BusWidgetBinder
import com.thebluepocket.app.widget.BusWidgetCapacity
import com.thebluepocket.app.widget.BusWidgetIntents
import com.thebluepocket.app.widget.BusWidgetKeys
import com.thebluepocket.app.widget.BusWidgetPresenter
import com.thebluepocket.app.widget.BusWidgetRefresh
import com.thebluepocket.app.widget.BusWidgetSizeReader
import com.thebluepocket.app.widget.BusWidgetTickAlarm
import com.thebluepocket.app.widget.WidgetSize
import es.antonborri.home_widget.HomeWidgetPlugin
import es.antonborri.home_widget.HomeWidgetProvider

private const val TAG = BusWidgetKeys.LOG_TAG

/**
 * Renders the pinned bus route in the Home Screen widget.
 *
 * Only the entry points live here: the class name is the widget's identity on people's home
 * screens, so it must not move. Everything else is in the `widget` package.
 */
class BusWidgetProvider : HomeWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        if (appWidgetIds.isEmpty()) return

        BusWidgetRefresh.maybeTriggerBackgroundRefresh(context, widgetData)

        // Don't paint a half-written snapshot; schedule a short retry wake-up so
        // StartsLater/Paused alarms are never cancelled during a write.
        if (BusWidgetRefresh.isWriteInProgress(widgetData)) {
            BusWidgetTickAlarm.schedule(
                context,
                javaClass,
                widgetData,
                System.currentTimeMillis() + WRITE_RETRY_MS,
            )
            return
        }

        // When each widget's content changes next; the alarm wakes for the earliest.
        val targets = ArrayList<Long>()
        var anyFailed = false

        // The tick alarm is one-shot, so it must be re-armed even if a render throws;
        // otherwise the widget stays frozen until something else triggers an update.
        try {
            appWidgetIds.forEach { widgetId ->
                try {
                    renderWidget(context, appWidgetManager, widgetId, widgetData)?.let(targets::add)
                } catch (e: Exception) {
                    anyFailed = true
                    // Skip this widget for this tick; the next tick retries.
                    Log.e(TAG, "onUpdate: failed to render widget $widgetId", e)
                }
            }
        } catch (e: Exception) {
            anyFailed = true
            Log.e(TAG, "onUpdate: unexpected failure while rendering widgets", e)
        } finally {
            // Always re-arm, even after a failed render.
            val nextTarget = targets.minOrNull()
                ?: if (anyFailed) System.currentTimeMillis() + RENDER_RETRY_MS else null
            BusWidgetTickAlarm.schedule(context, javaClass, widgetData, nextTarget)
        }
    }

    /**
     * Renders one widget at its own current size and returns the epoch its
     * content changes next (null when nothing is time-driven). Shared by the
     * periodic [onUpdate] and by [onAppWidgetOptionsChanged], so a resize
     * repaints with the same code path as a tick.
     *
     * The state is resolved once ([BusWidgetPresenter.resolve]); the widget's size then
     * picks which layout draws it ([BusWidgetSizeSelector]), so every size shows
     * the same facts at the level of detail that fits.
     */
    private fun renderWidget(
        context: Context,
        appWidgetManager: AppWidgetManager,
        widgetId: Int,
        widgetData: SharedPreferences,
        options: Bundle? = null,
    ): Long? {
        val hasPin = widgetData.getString(BusWidgetKeys.HAS_PIN, "false") == "true"
        val resolvedOptions = options ?: appWidgetManager.getAppWidgetOptions(widgetId)
        val fontScale = context.resources.configuration.fontScale
        val launch = BusWidgetIntents.openApp(context, widgetData, hasPin)

        val presentation = if (hasPin) BusWidgetPresenter.resolve(context, widgetData) else null
        val target: Long? = presentation?.nextTargetMs
        if (!hasPin) {
            // Nothing pinned: nothing to count down, so the minute tick must not outlive the pin.
            BusWidgetPresenter.setTicking(widgetData, false)
        }

        val buildForSize: (WidgetSize?) -> RemoteViews = { size ->
            if (presentation != null) {
                BusWidgetBinder.bindPinned(context, presentation, size, fontScale, launch)
            } else {
                BusWidgetBinder.bindEmpty(context, widgetData, size, fontScale, launch)
            }
        }

        // Android 12+ (API 31+): when the launcher reports exact sizes via
        // OPTION_APPWIDGET_SIZES (typically portrait + landscape), build one
        // exact RemoteViews per reported size so rotations switch instantly
        // without waiting for a broadcast, and resizes never fall back to a
        // mismatched fixed-lattice bucket (which could show fewer stops on a
        // taller widget). Fall back to the single reported size otherwise.
        val views = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            val reported = BusWidgetSizeReader.readReportedSizes(resolvedOptions)
                .filter { (w, h) -> w >= 40f && h >= 40f }
                .distinct()
                .take(BusWidgetCapacity.MAX_RESPONSIVE_SIZES)
            if (reported.isNotEmpty()) {
                val map = LinkedHashMap<SizeF, RemoteViews>(reported.size)
                for ((w, h) in reported) {
                    map[SizeF(w, h)] = buildForSize(WidgetSize(w, h))
                }
                RemoteViews(map)
            } else {
                buildForSize(BusWidgetSizeReader.read(context, resolvedOptions))
            }
        } else {
            buildForSize(BusWidgetSizeReader.read(context, resolvedOptions))
        }
        appWidgetManager.updateAppWidget(widgetId, views)
        return target
    }

    /**
     * The user resized the widget, rotated the phone, or (un)folded it: the
     * number of stops that fit has changed, so repaint just this widget now
     * instead of waiting for the next tick. Deliberately does NOT touch the
     * tick alarm: the content is the same, only its size changed.
     */
    override fun onAppWidgetOptionsChanged(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int,
        newOptions: Bundle?,
    ) {
        super.onAppWidgetOptionsChanged(context, appWidgetManager, appWidgetId, newOptions)
        try {
            val data = HomeWidgetPlugin.getData(context)
            // Same torn-read guard as onUpdate: never paint a half-written snapshot.
            if (BusWidgetRefresh.isWriteInProgress(data)) return
            renderWidget(context, appWidgetManager, appWidgetId, data, newOptions)
        } catch (e: Exception) {
            // The next tick repaints at the new size anyway.
            Log.e(TAG, "onAppWidgetOptionsChanged: failed to repaint widget $appWidgetId", e)
        }
    }

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        val action = intent.action
        // "Alarms & reminders" was granted or taken away (the system drops the exact alarms when
        // it is revoked). Arm the tick again so it is exact, or inexact, from now on.
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S &&
            action == AlarmManager.ACTION_SCHEDULE_EXACT_ALARM_PERMISSION_STATE_CHANGED
        ) {
            BusWidgetTickAlarm.schedule(context, javaClass)
            return
        }
        // Wall-clock changes invalidate ELAPSED_REALTIME alarms, and app updates drop them.
        if (action == Intent.ACTION_TIME_CHANGED || action == Intent.ACTION_MY_PACKAGE_REPLACED) {
            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(ComponentName(context, javaClass))
            if (ids.isNotEmpty()) {
                onUpdate(context, manager, ids, HomeWidgetPlugin.getData(context))
            }
        }
    }

    companion object {
        private const val WRITE_RETRY_MS = 5_000L
        private const val RENDER_RETRY_MS = 60_000L
    }

    override fun onEnabled(context: Context) {
        super.onEnabled(context)
        BusWidgetTickAlarm.schedule(context, javaClass)
    }

    override fun onDisabled(context: Context) {
        BusWidgetTickAlarm.cancel(context, javaClass)
        try {
            WorkManager.getInstance(context)
                .cancelUniqueWork(BusWidgetKeys.PERIODIC_REFRESH_UNIQUE_NAME)
        } catch (e: Exception) {
            Log.e(TAG, "onDisabled: failed to cancel periodic refresh", e)
        }
        super.onDisabled(context)
    }
}
