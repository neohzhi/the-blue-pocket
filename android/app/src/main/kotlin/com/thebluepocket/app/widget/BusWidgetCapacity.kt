package com.thebluepocket.app.widget

import kotlin.math.ceil
import kotlin.math.max
import kotlin.math.min

/**
 * Decides how many stop rows (and whether the next-bus chip) fit in the widget
 * at its current size. Pure Kotlin on purpose (no Android classes) so it can be
 * unit-tested on the JVM.
 *
 * RemoteViews cannot measure anything, so this ESTIMATES the layout in
 * bus_widget.xml / bus_widget_stop_row.xml. The numbers below mirror those
 * files; change one, change the other. Estimates lean pessimistic (text is
 * measured slightly wide, a safety margin is reserved), because the failure
 * modes are not symmetric: one row too few leaves a little air at the bottom,
 * one row too many clips the last row.
 *
 * Priority when space is tight (earlier wins, later is dropped first):
 *   1. the headline (next stop + countdown)  - always kept, never counted here
 *   2. the first following stop
 *   3. the next-bus chip
 *   4. further following stops, up to [MAX_STOP_ROWS]
 * Strictly in that order: if an item does not fit, nothing after it is tried.
 * They are drawn as: stop rows first, then the chip at the bottom.
 */
internal object BusWidgetCapacity {

    // ---- Mirrors of the XML (dp / sp) ---------------------------------------
    private const val PAD_H = 14f
    private const val PAD_TOP = 8f
    private const val PAD_BOTTOM = 12f
    private const val HEADER_MIN = 48f           // 48dp refresh button sets the floor
    private const val HEADER_CHIP = 22f
    private const val HEADER_GAP_AFTER_CHIP = 8f
    private const val HEADER_GAP_BEFORE_BADGE = 6f
    private const val HEADER_REFRESH_NET = 50f   // 48dp + 2dp start margin (no negative end margin)
    private const val BADGE_H_PADDING = 18f      // 8 + 8 padding + 2 stroke
    private const val BADGE_MAX_WIDTH = 112f     // android:maxWidth on @id/badge_label

    private const val ETA_TOP_GAP = 8f
    private const val ETA_LINE_GAP = 3f
    private const val CAPTION_GAP = 6f

    private const val FIRST_ROW_GAP = 8f         // 3dp container margin + 5dp row padding
    private const val NEXT_ROW_GAP = 5f
    private const val ROW_TIME_GAP = 8f

    private const val CHIP_TOP_GAP = 8f
    private const val CHIP_V_PADDING = 8f        // 4 + 4
    private const val CHIP_STROKE = 2f

    /** Font metrics: Roboto ascent + descent with includeFontPadding. */
    private const val LINE_FACTOR = 1.17f

    /** Taller line factor for Indic scripts (e.g. Tamil) with stacked vowel signs. */
    private const val TALL_LINE_FACTOR = 1.28f

    /** Slack for launcher insets / rounding / estimate error. */
    private const val SAFETY = 6f

    /** Android accepts at most this many sizes in one responsive RemoteViews. */
    const val MAX_RESPONSIVE_SIZES = 16

    /**
     * Merges [fixed] with sizes reported by the launcher via OPTION_APPWIDGET_SIZES.
     * Each valid reported size replaces the nearest fixed entry so the total never
     * exceeds [MAX_RESPONSIVE_SIZES].
     */
    fun withExactSizes(
        fixed: List<Pair<Float, Float>>,
        reported: List<Pair<Float, Float>>,
    ): List<Pair<Float, Float>> {
        val out = fixed.toMutableList()
        val exact = reported
            .filter { it.first >= 40f && it.second >= 40f }
            .map { (w, h) -> kotlin.math.round(w) to kotlin.math.round(h) }
            .distinct()
            .take(4)
        for (e in exact) {
            if (e in out) continue
            if (out.size >= MAX_RESPONSIVE_SIZES) {
                val nearest = out.indices.minByOrNull { i ->
                    val dx = out[i].first - e.first
                    val dy = out[i].second - e.second
                    dx * dx + dy * dy
                } ?: break
                out.removeAt(nearest)
            }
            out.add(e)
        }
        return out
    }

    const val MAX_STOP_ROWS = 8

    /** Assumed when the launcher reports no usable size (a roughly 4x2 Pixel cell). */
    const val FALLBACK_WIDTH_DP = 320f
    const val FALLBACK_HEIGHT_DP = 160f

    data class Content(
        val routeName: String,
        val updatedText: String,
        val badgeText: String,
        val captionText: String,
        val headlineStop: String,
        /** Candidate following stops in order: name to time text. */
        val rows: List<Pair<String, String>>,
        val hasBusRow: Boolean,
    )

    data class Plan(
        val stopRows: Int,
        val showBusRow: Boolean,
        /** Height left over after the plan, in dp; negative means nothing fits. */
        val spareDp: Float,
    )

    fun plan(widthDp: Float, heightDp: Float, fontScale: Float, content: Content): Plan {
        val w = if (widthDp > 0f) widthDp else FALLBACK_WIDTH_DP
        val h = if (heightDp > 0f) heightDp else FALLBACK_HEIGHT_DP
        val fs = if (fontScale > 0f) fontScale else 1f
        val inner = w - 2 * PAD_H

        // Fixed part: padding + header + headline block.
        val header = headerHeight(inner, fs, content)
        val headline = headlineHeight(inner, fs, content)
        var remaining = h - (PAD_TOP + PAD_BOTTOM + header + headline + SAFETY)

        val rowHeights = content.rows.take(MAX_STOP_ROWS).mapIndexed { i, (name, time) ->
            val timeW = textWidth(time, 11.5f, fs, bold = true)
            val nameW = inner - timeW - ROW_TIME_GAP
            val lines = lineCount(name, 11.5f, fs, bold = false, widthDp = nameW, maxLines = 2)
            (if (i == 0) FIRST_ROW_GAP else NEXT_ROW_GAP) + lines * lineHeightFor(name, 11.5f, fs)
        }
        val chipHeight = CHIP_TOP_GAP + CHIP_V_PADDING + CHIP_STROKE +
            max(12f, lineHeight(12.5f, fs))

        var rows = 0
        var chip = false
        // Strict priority order, never skipping ahead: the first item that does
        // not fit blocks everything after it. That keeps the card monotonic -
        // making the widget taller can only ADD content, never swap a row for
        // the chip or drop a row it already showed.
        var blocked = false

        // 2. first following stop
        if (rowHeights.isNotEmpty()) {
            if (rowHeights[0] <= remaining) {
                rows = 1
                remaining -= rowHeights[0]
            } else {
                blocked = true
            }
        }
        // 3. next-bus chip
        if (!blocked && content.hasBusRow) {
            if (chipHeight <= remaining) {
                chip = true
                remaining -= chipHeight
            } else {
                blocked = true
            }
        }
        // 4. more stops while they fit
        if (!blocked) {
            while (rows in 1 until rowHeights.size && rowHeights[rows] <= remaining) {
                remaining -= rowHeights[rows]
                rows++
            }
        }
        return Plan(rows, chip, remaining)
    }

    // ---- Block heights -------------------------------------------------------

    /** Width left for the route name / update stamp column of the FULL header, in dp. */
    fun headerTextColumnWidth(widthDp: Float, fontScale: Float, c: Content): Float {
        val w = if (widthDp > 0f) widthDp else FALLBACK_WIDTH_DP
        val fs = if (fontScale > 0f) fontScale else 1f
        return headerColumnWidth(w - 2 * PAD_H, fs, c)
    }

    private fun headerColumnWidth(inner: Float, fs: Float, c: Content): Float {
        val badgeW = min(
            BADGE_MAX_WIDTH,
            textWidth(c.badgeText.uppercase(), 10f, fs, bold = true, letterSpacingEm = 0.03f) + BADGE_H_PADDING,
        )
        return inner - HEADER_CHIP - HEADER_GAP_AFTER_CHIP - HEADER_GAP_BEFORE_BADGE -
            badgeW - HEADER_REFRESH_NET
    }

    private fun headerHeight(inner: Float, fs: Float, c: Content): Float {
        val colW = headerColumnWidth(inner, fs, c)
        val routeLines = lineCount(c.routeName, 12f, fs, bold = true, widthDp = colW, maxLines = 2)
        val updLines = lineCount(c.updatedText, 10f, fs, bold = false, widthDp = colW, maxLines = 2)
        val text = routeLines * lineHeightFor(c.routeName, 12f, fs) + 1f + updLines * lineHeightFor(c.updatedText, 10f, fs)
        return max(HEADER_MIN, text)
    }

    private fun headlineHeight(inner: Float, fs: Float, c: Content): Float {
        val capW = if (c.captionText.isEmpty()) 0f else
            textWidth(c.captionText.uppercase(), 9.5f, fs, bold = true, letterSpacingEm = 0.06f) + CAPTION_GAP
        val lines = lineCount(c.headlineStop, 12f, fs, bold = true, widthDp = inner - capW, maxLines = 2)
        return ETA_TOP_GAP + lines * lineHeightFor(c.headlineStop, 12f, fs) + ETA_LINE_GAP + lineHeight(21f, fs)
    }

    // ---- Text estimation -----------------------------------------------------

    internal fun lineHeight(sp: Float, fontScale: Float): Float = ceil(sp * fontScale * LINE_FACTOR)

    internal fun lineHeightFor(text: String, sp: Float, fontScale: Float): Float {
        val factor = if (containsTallScript(text)) TALL_LINE_FACTOR else LINE_FACTOR
        return ceil(sp * fontScale * factor)
    }

    private fun containsTallScript(text: String): Boolean =
        text.any { it.code in 0x0900..0x0DFF }

    /** Average Roboto / fallback advance in em, by glyph class. Deliberately a touch wide. */
    private fun glyphEm(c: Char): Float {
        val code = c.code
        return when {
            c == ' ' -> 0.26f
            code in 0x0300..0x036F -> 0.0f              // Latin combining marks
            code == 0x0B82 || code in 0x0BBE..0x0BCD || code == 0x0BD7 -> 0.30f // Tamil vowel/combining signs
            code in 0x0900..0x0DFF -> 0.95f             // Indic scripts (incl. Tamil)
            code >= 0x2E80 -> 1.0f                      // CJK
            c == '\u2192' -> 0.95f                      // arrow
            c == 'm' || c == 'w' -> 0.86f
            c == 'M' || c == 'W' -> 0.92f
            "il.,:;'|!".indexOf(c) >= 0 -> 0.27f
            "fjrt()[]-/".indexOf(c) >= 0 -> 0.36f
            c == '&' -> 0.68f
            c.isUpperCase() -> 0.68f
            c.isDigit() -> 0.58f
            else -> 0.55f
        }
    }

    fun textWidth(
        text: String,
        sp: Float,
        fontScale: Float,
        bold: Boolean,
        letterSpacingEm: Float = 0f,
    ): Float {
        val size = sp * fontScale
        var em = 0f
        for (ch in text) em += glyphEm(ch)
        return em * size * (if (bold) 1.08f else 1f) + text.length * letterSpacingEm * size
    }

    /** Greedy word wrap using [textWidth]; result is clamped to [maxLines] like the ellipsizing TextView. */
    fun lineCount(
        text: String,
        sp: Float,
        fontScale: Float,
        bold: Boolean,
        widthDp: Float,
        maxLines: Int,
    ): Int {
        if (text.isEmpty()) return 1
        if (widthDp <= 8f) return maxLines            // no room at all: assume the worst
        val space = glyphEm(' ') * sp * fontScale
        var lines = 1
        var x = 0f
        for (word in text.split(' ')) {
            if (word.isEmpty()) continue
            val w = textWidth(word, sp, fontScale, bold)
            if (x > 0f && x + space + w <= widthDp) {
                x += space + w
            } else if (x == 0f && w <= widthDp) {
                x = w
            } else {
                if (x > 0f) lines++                   // start a new line for this word
                if (w <= widthDp) {
                    x = w
                } else {                              // longer than a line: breaks mid-word
                    val extra = ceil(w / widthDp).toInt() - 1
                    lines += extra
                    x = w - extra * widthDp
                }
            }
            if (lines >= maxLines) return maxLines
        }
        return min(lines, maxLines)
    }
}
