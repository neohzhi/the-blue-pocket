package com.thebluepocket.app.widget

import android.app.PendingIntent
import android.content.Context
import android.content.SharedPreferences
import android.net.Uri
import android.util.Log
import android.util.TypedValue
import android.view.View
import android.widget.RemoteViews
import androidx.core.content.ContextCompat
import com.thebluepocket.app.R
import com.thebluepocket.app.widget.BusWidgetFormat.looksLikeRawKey
import es.antonborri.home_widget.HomeWidgetBackgroundIntent

/** Draws one [Presentation] into the layout that fits the widget's size. */
internal object BusWidgetBinder {
    private const val TAG = BusWidgetKeys.LOG_TAG

    /** Text size of a status badge shown as the strip's value (the countdown uses the layout's 18sp). */
    private const val STRIP_BADGE_SP = 12f

    fun bindPinned(
        context: Context,
        p: Presentation,
        size: WidgetSize?,
        fontScale: Float,
        launch: PendingIntent,
    ): RemoteViews {
        val w = size?.widthDp ?: 0f
        val h = size?.heightDp ?: 0f
        val sizeClass = BusWidgetSizeSelector.select(w, h, fontScale, p.capacityContent())
        if (Log.isLoggable(TAG, Log.DEBUG)) Log.d(TAG, "layout=$sizeClass size=${w}x${h}dp fontScale=$fontScale")
        return when (sizeClass) {
            BusWidgetSizeClass.FULL -> bindFull(context, p, w, h, fontScale, launch)
            BusWidgetSizeClass.STRIP -> bindStrip(context, p, w, h, fontScale, launch)
            BusWidgetSizeClass.TILE -> bindTile(context, p, h, fontScale, launch)
        }
    }

    private fun bindFull(
        context: Context,
        p: Presentation,
        widthDp: Float,
        heightDp: Float,
        fontScale: Float,
        launch: PendingIntent,
    ): RemoteViews {
        val views = RemoteViews(context.packageName, R.layout.bus_widget)
        views.setViewVisibility(R.id.content_group, View.VISIBLE)
        views.setViewVisibility(R.id.empty_group, View.GONE)
        views.setTextViewText(R.id.route_name, p.routeName)
        views.setTextViewText(R.id.updated_at, p.updatedText)
        views.setTextViewText(R.id.badge_label, p.badgeText)
        applyBadge(context, views, p.badgeTone)

        var shownRows: List<StopRowData> = emptyList()
        var shownBus: BusRowData? = null
        when (val body = p.body) {
            is Body.Status -> {
                views.setViewVisibility(R.id.stops_section, View.GONE)
                views.setViewVisibility(R.id.status_message, if (body.message.isEmpty()) View.GONE else View.VISIBLE)
                views.setTextViewText(R.id.status_message, body.message)
            }
            is Body.Blank -> {
                views.setViewVisibility(R.id.stops_section, View.GONE)
                views.setViewVisibility(R.id.status_message, View.GONE)
            }
            is Body.Live -> {
                views.setViewVisibility(R.id.status_message, View.GONE)
                views.setViewVisibility(R.id.stops_section, View.VISIBLE)
                views.setViewVisibility(R.id.eta_row, View.VISIBLE)
                views.setViewVisibility(R.id.eta_line, View.VISIBLE)
                views.setTextViewText(R.id.eta_stop_caption, body.caption.uppercase())
                views.setViewVisibility(R.id.eta_stop_caption, if (body.caption.isEmpty()) View.GONE else View.VISIBLE)
                views.setTextViewText(R.id.eta_stop_name, body.stopName)
                views.setTextViewText(R.id.eta_line, body.etaLine)

                // The planner decides how many following stops (and the bus chip) fit.
                val plan = BusWidgetCapacity.plan(widthDp, heightDp, fontScale, p.capacityContent())
                if (Log.isLoggable(TAG, Log.DEBUG)) {
                    Log.d(TAG, "stops plan: rows=${plan.stopRows}/${body.rows.size} bus=${plan.showBusRow} spare=${plan.spareDp}dp")
                }
                shownRows = body.rows.take(plan.stopRows)
                shownBus = if (plan.showBusRow) body.bus else null
                bindStops(context, views, shownRows)
                bindBusRow(context, views, shownBus)
            }
        }
        views.setContentDescription(R.id.content_group, p.describe(shownRows, shownBus))
        wireRefresh(context, views, p.refreshLabel)
        views.setOnClickPendingIntent(R.id.content_group, launch)
        return views
    }

    /** The text a compact layout shows, derived from the same presentation as FULL. */
    private data class CompactText(
        val title: String,
        /** Strip: second line under the title. Tile: the route row. */
        val subtitle: String,
        val value: String,
        /** A longer sentence may use two lines for the title. */
        val longTitle: Boolean,
    )

    private fun compactText(context: Context, p: Presentation): CompactText {
        // "May be outdated" without the leading separator, for the one line a compact layout has.
        val stale = context.getString(R.string.bus_widget_stale_suffix).trim().removePrefix("·").trim()
        return when (val body = p.body) {
            is Body.Live -> CompactText(
                title = body.stopName,
                subtitle = if (p.isStale) "${p.routeName} · $stale" else "${p.routeName} · ${p.badgeText}",
                value = body.shortEta.ifEmpty { body.etaLine },
                longTitle = false,
            )
            is Body.Status -> CompactText(
                title = body.message.ifEmpty { p.routeName },
                subtitle = if (p.isStale) "${p.routeName} · $stale" else p.routeName,
                value = p.badgeText,
                longTitle = true,
            )
            is Body.Blank -> CompactText(p.routeName, if (p.isStale) stale else "", p.badgeText, longTitle = false)
        }
    }

    private fun bindStrip(
        context: Context,
        p: Presentation,
        widthDp: Float,
        heightDp: Float,
        fontScale: Float,
        launch: PendingIntent,
    ): RemoteViews {
        val c = compactText(context, p)
        val valueSp = if (c.longTitle) STRIP_BADGE_SP else 18f
        val plan = BusWidgetSizeSelector.stripPlan(widthDp, heightDp, fontScale, c.title, c.subtitle, c.value, valueSp)
        val views = RemoteViews(context.packageName, R.layout.bus_widget_strip)
        views.setTextViewText(R.id.compact_title, c.title)
        views.setInt(R.id.compact_title, "setMaxLines", plan.titleLines)
        views.setInt(R.id.compact_subtitle, "setMaxLines", plan.subtitleLines)
        val showSubtitle = plan.showSubtitle && c.subtitle.isNotEmpty()
        views.setViewVisibility(R.id.compact_subtitle, if (showSubtitle) View.VISIBLE else View.GONE)
        views.setTextViewText(R.id.compact_subtitle, c.subtitle)
        bindCompactValue(context, views, c.value, p.isStale)
        // A status badge ("NEXT BUS", "ENDED") is a label, not a countdown: keep it small
        // so the title gets the width. Always set the size so RemoteViews.reapply()
        // restores 18sp when switching back to a live countdown.
        views.setTextViewTextSize(R.id.compact_value, TypedValue.COMPLEX_UNIT_SP, valueSp)
        views.setContentDescription(R.id.compact_group, p.describe(emptyList(), null))
        views.setOnClickPendingIntent(R.id.compact_group, launch)
        return views
    }

    private fun bindTile(
        context: Context,
        p: Presentation,
        heightDp: Float,
        fontScale: Float,
        launch: PendingIntent,
    ): RemoteViews {
        val c = compactText(context, p)
        val plan = BusWidgetSizeSelector.tilePlan(heightDp, fontScale)
        val views = RemoteViews(context.packageName, R.layout.bus_widget_tile)
        views.setViewVisibility(R.id.compact_header, if (plan.showHeader && p.routeName.isNotEmpty()) View.VISIBLE else View.GONE)
        // Keep the narrow TILE header focused on the route name (the badge/stale suffix
        // would ellipsize it into "Route B · C..." inside ~64dp); TalkBack still reads everything.
        views.setTextViewText(R.id.compact_subtitle, p.routeName)
        bindCompactValue(context, views, c.value, p.isStale)
        views.setViewVisibility(R.id.compact_title, if (plan.showTitle) View.VISIBLE else View.GONE)
        views.setTextViewText(R.id.compact_title, c.title)
        views.setInt(R.id.compact_title, "setMaxLines", plan.titleLines.coerceAtLeast(1))
        views.setContentDescription(R.id.compact_group, p.describe(emptyList(), null))
        views.setOnClickPendingIntent(R.id.compact_group, launch)
        return views
    }

    /** The countdown / badge. Dimmed when the snapshot is from a previous day, so it never reads as confident. */
    private fun bindCompactValue(context: Context, views: RemoteViews, value: String, isStale: Boolean) {
        views.setViewVisibility(R.id.compact_value, if (value.isEmpty()) View.GONE else View.VISIBLE)
        views.setTextViewText(R.id.compact_value, value)
        val color = if (isStale) R.color.bus_widget_text_secondary else R.color.bus_widget_text_primary
        views.setTextColor(R.id.compact_value, ContextCompat.getColor(context, color))
    }

    private fun wireRefresh(context: Context, views: RemoteViews, refreshLabel: String) {
        try {
            val refreshIntent = HomeWidgetBackgroundIntent.getBroadcast(
                context,
                Uri.parse("thebluepocket://refreshWidget"),
            )
            views.setOnClickPendingIntent(R.id.refresh_button, refreshIntent)
        } catch (e: Exception) {
            Log.e(TAG, "wireRefresh: failed to wire refresh button", e)
        }
        views.setContentDescription(R.id.refresh_button, refreshLabel)
    }

    private fun applyBadge(context: Context, views: RemoteViews, tone: String) {
        val background = when (tone) {
            "secondary" -> R.drawable.bus_widget_badge_secondary
            "muted" -> R.drawable.bus_widget_badge_muted
            "alert" -> R.drawable.bus_widget_badge_alert
            else -> R.drawable.bus_widget_badge_primary
        }
        val foreground = when (tone) {
            "secondary" -> R.color.bus_widget_badge_secondary_fg
            "muted" -> R.color.bus_widget_badge_muted_fg
            "alert" -> R.color.bus_widget_badge_alert_fg
            else -> R.color.bus_widget_badge_primary_fg
        }
        views.setInt(R.id.badge_label, "setBackgroundResource", background)
        views.setTextColor(R.id.badge_label, ContextCompat.getColor(context, foreground))
    }

    /**
     * The following stops: one quiet "stop name ...... time" row each, added
     * into the container at runtime. The container is cleared first because the
     * host may re-apply this RemoteViews on top of the previous hierarchy
     * (same layout id), which would otherwise stack old rows under new ones.
     */
    private fun bindStops(context: Context, views: RemoteViews, rows: List<StopRowData>) {
        views.removeAllViews(R.id.stops_container)
        if (rows.isEmpty()) {
            views.setViewVisibility(R.id.stops_container, View.GONE)
            return
        }
        views.setViewVisibility(R.id.stops_container, View.VISIBLE)
        for (row in rows) {
            val rowViews = RemoteViews(context.packageName, R.layout.bus_widget_stop_row)
            rowViews.setTextViewText(R.id.stop_row_name, row.name)
            rowViews.setTextViewText(R.id.stop_row_time, row.time)
            views.addView(R.id.stops_container, rowViews)
        }
    }

    /**
     * The bus row is a different element from the stop rows, not a restyled
     * one: its own full-width chip with a bus icon, an uppercase bold label and
     * bold time. Gold for the Next Bus (same hue as the NEXT BUS badge),
     * neutral for the Following Bus, so no one reads it as another stop.
     */
    private fun bindBusRow(context: Context, views: RemoteViews, row: BusRowData?) {
        if (row == null) {
            views.setViewVisibility(R.id.bus_row, View.GONE)
            return
        }
        val background = if (row.isNextBus) R.drawable.bus_widget_next_bus_row else R.drawable.bus_widget_following_bus_row
        val fg = ContextCompat.getColor(
            context,
            if (row.isNextBus) R.color.bus_widget_next_bus_row_fg else R.color.bus_widget_badge_muted_fg,
        )
        views.setViewVisibility(R.id.bus_row, View.VISIBLE)
        views.setInt(R.id.bus_row, "setBackgroundResource", background)
        views.setInt(R.id.bus_row_icon, "setColorFilter", fg)
        views.setTextViewText(R.id.bus_row_label, row.label.uppercase())
        views.setTextViewText(R.id.bus_row_time, row.time)
        views.setTextColor(R.id.bus_row_label, fg)
        views.setTextColor(R.id.bus_row_time, fg)
    }

    fun bindEmpty(
        context: Context,
        data: SharedPreferences,
        size: WidgetSize?,
        fontScale: Float,
        launch: PendingIntent,
    ): RemoteViews {
        // Before the app has ever written a snapshot (widget added straight from the
        // picker) these keys are missing: fall back to short localized strings.
        val title = (data.getString("widget_empty_title", "") ?: "")
            .takeUnless { it.isEmpty() || looksLikeRawKey(it) }
            ?: context.getString(R.string.bus_widget_empty_title)
        val body = (data.getString("widget_empty_body", "") ?: "")
            .takeUnless { it.isEmpty() || looksLikeRawKey(it) }
            ?: context.getString(R.string.bus_widget_empty_body)
        val description = "$title. $body"

        val w = size?.widthDp ?: 0f
        val h = size?.heightDp ?: 0f
        return when (BusWidgetSizeSelector.select(w, h, fontScale, null)) {
            BusWidgetSizeClass.FULL -> {
                val views = RemoteViews(context.packageName, R.layout.bus_widget)
                views.setViewVisibility(R.id.content_group, View.GONE)
                views.setViewVisibility(R.id.empty_group, View.VISIBLE)
                views.setTextViewText(R.id.empty_title, title)
                views.setTextViewText(R.id.empty_body, body)
                views.setContentDescription(R.id.empty_group, description)
                views.setOnClickPendingIntent(R.id.empty_group, launch)
                views
            }
            BusWidgetSizeClass.STRIP -> {
                val plan = BusWidgetSizeSelector.stripPlan(w, h, fontScale, title, body, null)
                val views = RemoteViews(context.packageName, R.layout.bus_widget_strip)
                views.setTextViewText(R.id.compact_title, title)
                views.setInt(R.id.compact_title, "setMaxLines", plan.titleLines)
                views.setInt(R.id.compact_subtitle, "setMaxLines", plan.subtitleLines)
                views.setViewVisibility(R.id.compact_subtitle, if (plan.showSubtitle) View.VISIBLE else View.GONE)
                views.setTextViewText(R.id.compact_subtitle, body)
                views.setViewVisibility(R.id.compact_value, View.GONE)
                views.setContentDescription(R.id.compact_group, description)
                views.setOnClickPendingIntent(R.id.compact_group, launch)
                views
            }
            BusWidgetSizeClass.TILE -> {
                val views = RemoteViews(context.packageName, R.layout.bus_widget_tile)
                views.setViewVisibility(R.id.compact_header, View.GONE)
                views.setViewVisibility(R.id.compact_value, View.GONE)
                views.setViewVisibility(R.id.compact_title, View.VISIBLE)
                views.setTextViewText(R.id.compact_title, title)
                views.setInt(R.id.compact_title, "setMaxLines", BusWidgetSizeSelector.tileEmptyLines(h, fontScale))
                views.setContentDescription(R.id.compact_group, description)
                views.setOnClickPendingIntent(R.id.compact_group, launch)
                views
            }
        }
    }
}
