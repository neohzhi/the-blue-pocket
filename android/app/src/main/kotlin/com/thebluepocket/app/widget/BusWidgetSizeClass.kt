package com.thebluepocket.app.widget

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

internal data class StripPlan(
    val titleLines: Int,
    val showSubtitle: Boolean,
    /** 1 or 2. The route line wraps onto a second line only when the text needs it and the cell has the height. */
    val subtitleLines: Int = 1,
)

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

    /**
     * Canonical size lattice for Android 12+ responsive RemoteViews (max 16).
     * Covers 2x1..5x4 cells across Pixel, Samsung, and tablet launchers.
     */
    val RESPONSIVE_SIZES: List<Pair<Float, Float>> = listOf(
        110f to 40f, 110f to 60f, 110f to 110f, 140f to 150f,
        180f to 50f, 180f to 110f, 180f to 180f,
        250f to 50f, 250f to 110f, 250f to 140f,
        320f to 60f, 320f to 140f, 320f to 160f,
        320f to 210f, 320f to 280f, 320f to 360f,
    )

    // ---- Mirrors of bus_widget_strip.xml / bus_widget_tile.xml (dp / sp) ----
    private const val STRIP_PAD_V = 12f            // 6 + 6
    private const val STRIP_SUBTITLE_MIN_WIDTH = 200f
    private const val STRIP_PAD_H = 24f            // 12 + 12
    private const val STRIP_ICON = 24f
    private const val STRIP_GAP = 16f              // 8 + 8 around the text column
    private const val STRIP_VALUE_MAX = 110f       // android:maxWidth of compact_value
    private const val STRIP_VALUE_SP = 18f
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

    /** Max lines for the empty-state title in a TILE so short 2x1 cells never clip. */
    fun tileEmptyLines(heightDp: Float, fontScale: Float): Int {
        val height = h(heightDp)
        val scale = fs(fontScale)
        val lineH = BusWidgetCapacity.lineHeight(TILE_TITLE_SP, scale)
        val avail = height - (TILE_PAD_V + SAFETY)
        return when {
            avail >= 3 * lineH -> 3
            avail >= 2 * lineH -> 2
            else -> 1
        }
    }

    /**
     * What a STRIP shows at this size. A clipped stop name or status sentence is
     * worse than a missing route line, so spare height goes to the title's second
     * line first, then to the subtitle: both, a two-line title alone, or one line
     * plus subtitle, whichever fits.
     *
     * When the real [title] / [subtitle] / [value] texts are passed the plan is
     * text-aware: a line is only spent where the text would otherwise be cut, so
     * a short stop name leaves its spare height to the route line, which then
     * wraps to two lines instead of ending in an ellipsis. Without texts the
     * original height-only behaviour applies.
     *
     * [valueSp] should match the actual rendered text size of `compact_value`
     * (e.g. `12f` for status badges, `18f` for countdowns).
     */
    fun stripPlan(
        widthDp: Float,
        heightDp: Float,
        fontScale: Float,
        title: String? = null,
        subtitle: String? = null,
        value: String? = null,
        valueSp: Float = STRIP_VALUE_SP,
    ): StripPlan {
        val scale = fs(fontScale)
        val height = h(heightDp)
        val titleH = if (title != null) BusWidgetCapacity.lineHeightFor(title, 12f, scale) else BusWidgetCapacity.lineHeight(12f, scale)
        val subH = if (subtitle != null) BusWidgetCapacity.lineHeightFor(subtitle, 10f, scale) else BusWidgetCapacity.lineHeight(10f, scale)
        val base = STRIP_PAD_V + SAFETY
        val subtitleFitsWidth = w(widthDp) >= STRIP_SUBTITLE_MIN_WIDTH
        fun fits(titleLines: Int, subLines: Int) =
            height >= ceil(base + titleLines * titleH + subLines * subH)

        if (title == null || subtitle == null) {
            val twoLines = height >= ceil(base + 2 * titleH)
            val bothFit = twoLines && height >= ceil(base + 2 * titleH + subH)
            val oneLinePlusSubtitle = height >= ceil(base + titleH + subH)
            return StripPlan(
                titleLines = if (twoLines) 2 else 1,
                showSubtitle = subtitleFitsWidth && (bothFit || (!twoLines && oneLinePlusSubtitle)),
            )
        }

        // Width of the text column: whatever the icon and the countdown/badge leave.
        val valueW = if (value.isNullOrEmpty()) 0f else
            minOf(
                BusWidgetCapacity.textWidth(value, valueSp, scale, bold = true) + 2f,
                STRIP_VALUE_MAX,
            ) + 8f
        val col = w(widthDp) - STRIP_PAD_H - STRIP_ICON - STRIP_GAP - (if (valueW > 0f) valueW else 0f)

        var titleWant = BusWidgetCapacity.lineCount(title, 12f, scale, bold = true, widthDp = col, maxLines = 2)
        var subWant = if (!subtitleFitsWidth || subtitle.isEmpty()) 0 else
            BusWidgetCapacity.lineCount(subtitle, 10f, scale, bold = false, widthDp = col, maxLines = 2)

        // Give up the nicest-to-have lines first: the route's second line, then the
        // route line itself, and only then the stop name's second line.
        while (!fits(titleWant, subWant) && (titleWant > 1 || subWant > 0)) {
            when {
                subWant == 2 -> subWant = 1
                subWant == 1 && titleWant == 2 -> subWant = 0
                titleWant == 2 -> titleWant = 1
                else -> subWant = 0
            }
        }
        // Single-line fallback (a cell too short for even one title + subtitle row).
        if (!fits(titleWant, subWant) && subWant > 0) subWant = 0
        return StripPlan(
            titleLines = titleWant,
            showSubtitle = subWant > 0,
            subtitleLines = subWant.coerceAtLeast(1),
        )
    }
}
