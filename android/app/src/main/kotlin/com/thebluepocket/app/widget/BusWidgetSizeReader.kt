package com.thebluepocket.app.widget

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.res.Configuration
import android.os.Bundle

internal data class WidgetSize(val widthDp: Float, val heightDp: Float)

/** Reads the widget's size from the options the launcher reports. */
internal object BusWidgetSizeReader {
    /**
     * Size of the widget in dp as the launcher reports it. In portrait the
     * widget is MIN_WIDTH wide and MAX_HEIGHT tall; in landscape MAX_WIDTH and
     * MIN_HEIGHT. Returns null when the launcher reports nothing usable (some
     * OEM launchers), in which case [BusWidgetCapacity] assumes a 4x2 cell.
     */
    fun read(context: Context, options: Bundle?): WidgetSize? {
        if (options == null) return null
        val landscape =
            context.resources.configuration.orientation == Configuration.ORIENTATION_LANDSCAPE
        val width = options.getInt(
            if (landscape) AppWidgetManager.OPTION_APPWIDGET_MAX_WIDTH
            else AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH,
            0,
        )
        val height = options.getInt(
            if (landscape) AppWidgetManager.OPTION_APPWIDGET_MIN_HEIGHT
            else AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT,
            0,
        )
        return if (width > 0 && height > 0) WidgetSize(width.toFloat(), height.toFloat()) else null
    }
}
