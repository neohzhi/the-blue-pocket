package com.thebluepocket.app

import kotlin.math.ceil

/**
 * Which of the three layouts a widget of a given size uses.
 *
 *  - FULL  (bus_widget.xml)       header + next stop + countdown + stop rows + bus chip
 *  - STRIP (bus_widget_strip.xml) one row: icon | stop name over route | short countdown
 *  - TILE  (bus_widget_tile.xml)  small vertical stack: [route] / big countdown / stop name
 *
 * Roughly, in launcher cells (n cells ~ 70n - 30 dp):
 *   2x1  -> TILE   (countdown, plus the stop name if the cell is tall enough)
 *   2x2+ -> TILE   (adds the route row and a second stop-name line as height allows)
 *   3x1, 4x1, 5x1 -> STRIP
 *   3x2 (short launchers) -> STRIP, or TILE when tall and narrow
 *   4x2 and up -> FULL when the real content fits, else STRIP
 *
 * FULL is chosen by asking [BusWidgetCapacity] whether the header and headline
 * fit, not by a fixed breakpoint, so large system fonts and long route names
 * fall back to a compact layout instead of clipping. Pure Kotlin for JVM tests.
 */
internal enum class BusWidgetSizeClass { FULL, STRIP, TILE }

internal data class TilePlan(val showHeader: Boolean, val showTitle: Boolean, val titleLines: Int)

internal data class StripPlan(val titleLines: Int, val showSubtitle: Boolean)

internal object BusWidgetSizeSelector {

    /** Narrower than this (2 cells) never fits a one-row strip usefully. */
    const val TILE_MAX_WIDTH_DP = 150f

    /** Tall and narrow (3x2, 3x3): a vertical stack uses the height a strip would waste. */
    const val TALL_NARROW_MIN_HEIGHT_DP = 84f
    const val TALL_NARROW_MAX_WIDTH_DP = 230f

    /** The FULL header needs this much for the route name, or it wraps letter by letter. */
    const val MIN_ROUTE_COLUMN_DP = 56f

    /** No route pinned: the empty state needs this much room to show icon, title and body. */
    const val EMPTY_FULL_MIN_WIDTH_DP = 200f
    const val EMPTY_FULL_MIN_HEIGHT_DP = 130f

    // ---- Mirrors of bus_widget_strip.xml / bus_widget_tile.xml (dp / sp) ----
    private const val STRIP_PAD_V = 12f            // 6 + 6
    private const val STRIP_SUBTITLE_MIN_WIDTH = 200f
    private const val TILE_PAD_V = 12f             // 6 + 6
    private const val TILE_VALUE_SP = 22f          // autosize maximum
    private const val TILE_TITLE_SP = 11f
    private const val TILE_TITLE_GAP = 1f
    private const val TILE_HEADER_H = 20f
    private const val TILE_HEADER_GAP = 4f
    private const val SAFETY = 4f

    private fun w(widthDp: Float) = if (widthDp > 0f) widthDp else BusWidgetCapacity.FALLBACK_WIDTH_DP
    private fun h(heightDp: Float) = if (heightDp > 0f) heightDp else BusWidgetCapacity.FALLBACK_HEIGHT_DP
    private fun fs(fontScale: Float) = if (fontScale > 0f) fontScale else 1f

    /** [content] is null for the empty (no route pinned) state. */
    fun select(
        widthDp: Float,
        heightDp: Float,
        fontScale: Float,
        content: BusWidgetCapacity.Content?,
    ): BusWidgetSizeClass {
        val width = w(widthDp)
        val height = h(heightDp)
        if (width < TILE_MAX_WIDTH_DP) return BusWidgetSizeClass.TILE
        if (fullFits(width, height, fs(fontScale), content)) return BusWidgetSizeClass.FULL
        return if (height >= TALL_NARROW_MIN_HEIGHT_DP && width < TALL_NARROW_MAX_WIDTH_DP) {
            BusWidgetSizeClass.TILE
        } else {
            BusWidgetSizeClass.STRIP
        }
    }

    private fun fullFits(
        width: Float,
        height: Float,
        fontScale: Float,
        content: BusWidgetCapacity.Content?,
    ): Boolean {
        if (content == null) {
            return width >= EMPTY_FULL_MIN_WIDTH_DP && height >= EMPTY_FULL_MIN_HEIGHT_DP
        }
        if (BusWidgetCapacity.headerTextColumnWidth(width, fontScale, content) < MIN_ROUTE_COLUMN_DP) {
            return false
        }
        // spareDp is negative exactly when the header + headline alone do not fit.
        return BusWidgetCapacity.plan(width, height, fontScale, content).spareDp >= 0f
    }

    /**
     * What a TILE shows at this height, in strict priority order (the first
     * item that does not fit blocks the rest, so a taller tile only ever adds):
     * countdown, stop name, route row, second stop-name line.
     */
    fun tilePlan(heightDp: Float, fontScale: Float): TilePlan {
        val height = h(heightDp)
        val scale = fs(fontScale)
        val titleLine = BusWidgetCapacity.lineHeight(TILE_TITLE_SP, scale)
        var remaining = height - (TILE_PAD_V + SAFETY + BusWidgetCapacity.lineHeight(TILE_VALUE_SP, scale))
        var showTitle = false
        var showHeader = false
        var lines = 0
        if (remaining >= TILE_TITLE_GAP + titleLine) {
            showTitle = true
            lines = 1
            remaining -= TILE_TITLE_GAP + titleLine
            if (remaining >= TILE_HEADER_H + TILE_HEADER_GAP) {
                showHeader = true
                remaining -= TILE_HEADER_H + TILE_HEADER_GAP
                if (remaining >= titleLine) lines = 2
            }
        }
        return TilePlan(showHeader, showTitle, lines)
    }

    /**
     * What a STRIP shows at this size. A clipped stop name or status sentence is
     * worse than a missing route line, so spare height goes to the title's second
     * line first, then to the subtitle: both, a two-line title alone, or one line
     * plus subtitle, whichever fits.
     */
    fun stripPlan(widthDp: Float, heightDp: Float, fontScale: Float): StripPlan {
        val scale = fs(fontScale)
        val height = h(heightDp)
        val title = BusWidgetCapacity.lineHeight(12f, scale)
        val sub = BusWidgetCapacity.lineHeight(10f, scale)
        val base = STRIP_PAD_V + SAFETY
        val subtitleFitsWidth = w(widthDp) >= STRIP_SUBTITLE_MIN_WIDTH
        val twoLines = height >= ceil(base + 2 * title)
        val bothFit = twoLines && height >= ceil(base + 2 * title + sub)
        val oneLinePlusSubtitle = height >= ceil(base + title + sub)
        return StripPlan(
            titleLines = if (twoLines) 2 else 1,
            showSubtitle = subtitleFitsWidth && (bothFit || (!twoLines && oneLinePlusSubtitle)),
        )
    }
}
