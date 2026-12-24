package com.thebluepocket.app.widget

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

/**
 * JVM unit tests for the dynamic-stops planner. Run with `./gradlew testDebugUnitTest`
 * (needs `testImplementation 'junit:junit:4.13.2'` in android/app/build.gradle).
 *
 * They assert properties (monotonic, priority order, bounds) rather than exact row
 * counts, so tuning the layout constants does not make them brittle.
 */
class BusWidgetCapacityTest {

    private val short = listOf("Dewan Ilmu", "Canselori", "Lecture Hall (DK)", "Alumni Lake",
        "Cafeteria PFI 2", "Pauh Putra Market", "Library", "FKC", "IMK", "PKU")
    private val long = listOf("Tuanku Syed Faizuddin Putra Library (PTSFP)",
        "Faculty of Electronic Engineering & Technology (FKTEN)",
        "Tunku Abdul Rahman Residential College (PFI 1 / KKTAR)",
        "Student Affairs & Alumni Department (HEPA)", "Faculty of Intelligent Computing (FKC)",
        "Institute of Engineering Mathematics (IMK)", "University Health Centre (PKU)",
        "Pauh Putra Residential College (Bumita)", "Central Bus Station (PFI)",
        "International Residential College (IRC)")

    private fun content(
        names: List<String> = short,
        count: Int = 10,
        bus: Boolean = true,
        headline: String = "PTSFP Library",
        updated: String = "Updated 5:16 PM",
    ) = BusWidgetCapacity.Content(
        routeName = "Route B",
        updatedText = updated,
        badgeText = "NEXT BUS",
        captionText = "NEXT STOP",
        headlineStop = headline,
        rows = (0 until count).map { names[it % names.size] to "9:${10 + it} AM" },
        hasBusRow = bus,
    )

    private fun plan(h: Float, c: BusWidgetCapacity.Content, w: Float = 330f, fs: Float = 1f) =
        BusWidgetCapacity.plan(w, h, fs, c)

    private val sweep = (60..520 step 5).map { it.toFloat() }

    // ---- sizes ------------------------------------------------------------

    @Test fun unknownSizeFallsBackToAFourByTwoCell() {
        val c = content()
        assertEquals(
            BusWidgetCapacity.plan(BusWidgetCapacity.FALLBACK_WIDTH_DP, BusWidgetCapacity.FALLBACK_HEIGHT_DP, 1f, c),
            BusWidgetCapacity.plan(0f, 0f, 1f, c),
        )
    }

    @Test fun invalidFontScaleIsTreatedAsNormal() {
        val c = content()
        assertEquals(plan(215f, c, fs = 1f), plan(215f, c, fs = 0f))
        assertEquals(plan(215f, c, fs = 1f), plan(215f, c, fs = -2f))
    }

    @Test fun tinyWidgetKeepsOnlyTheHeadline() {
        val p = plan(80f, content())
        assertEquals(0, p.stopRows)
        assertFalse(p.showBusRow)
    }

    @Test fun veryTallWidgetIsCappedAtMaxRows() {
        val p = plan(900f, content(count = 30))
        assertEquals(BusWidgetCapacity.MAX_STOP_ROWS, p.stopRows)
        assertTrue(p.showBusRow)
    }

    // ---- candidates -------------------------------------------------------

    @Test fun neverShowsMoreRowsThanThereAreStops() {
        assertEquals(3, plan(900f, content(count = 3)).stopRows)
        assertEquals(1, plan(900f, content(count = 1)).stopRows)
    }

    @Test fun lastStopOfTheTripShowsOnlyTheNextBusChip() {
        val p = plan(215f, content(count = 0))
        assertEquals(0, p.stopRows)
        assertTrue(p.showBusRow)
    }

    @Test fun lastBusOfTheDayNeverShowsAChip() {
        for (h in sweep) assertFalse("h=$h", plan(h, content(bus = false)).showBusRow)
    }

    @Test fun noStopsAndNoBusIsJustTheHeadline() {
        val p = plan(400f, content(count = 0, bus = false))
        assertEquals(0, p.stopRows)
        assertFalse(p.showBusRow)
    }

    // ---- priority and monotonicity ---------------------------------------

    @Test fun tallerWidgetOnlyEverAddsContent() {
        for (c in listOf(content(), content(long), content(long, headline = long[1]), content(bus = false))) {
            var prev = plan(sweep.first(), c)
            for (h in sweep.drop(1)) {
                val cur = plan(h, c)
                assertTrue("rows shrank at h=$h", cur.stopRows >= prev.stopRows)
                assertTrue("chip vanished at h=$h", cur.showBusRow || !prev.showBusRow)
                prev = cur
            }
        }
    }

    @Test fun priorityIsFirstStopThenChipThenMoreStops() {
        for (h in sweep) {
            val p = plan(h, content())
            if (p.showBusRow) assertTrue("chip without first stop at h=$h", p.stopRows >= 1)
            if (p.stopRows >= 2) assertTrue("2nd stop before chip at h=$h", p.showBusRow)
        }
    }

    @Test fun withoutABusTheMoreStopsAreNotBlockedByTheChip() {
        val withBus = (60..520 step 5).first { plan(it.toFloat(), content()).stopRows >= 2 }
        val withoutBus = (60..520 step 5).first { plan(it.toFloat(), content(bus = false)).stopRows >= 2 }
        assertTrue(withoutBus <= withBus)
    }

    @Test fun whateverIsPlacedActuallyFits() {
        for (c in listOf(content(), content(long))) for (h in sweep) {
            val p = plan(h, c)
            if (p.stopRows > 0 || p.showBusRow) assertTrue("negative spare at h=$h", p.spareDp >= 0f)
        }
    }

    // ---- text and font sensitivity ---------------------------------------

    @Test fun biggerSystemFontNeverFitsMore() {
        for (h in sweep) {
            val normal = plan(h, content(long), fs = 1f).stopRows
            val large = plan(h, content(long), fs = 1.5f).stopRows
            val huge = plan(h, content(long), fs = 2f).stopRows
            assertTrue("1.5x showed more at h=$h", large <= normal)
            assertTrue("2x showed more than 1.5x at h=$h", huge <= large)
        }
    }

    @Test fun longerNamesNeverFitMoreThanShortOnes() {
        for (h in sweep) assertTrue("h=$h", plan(h, content(long)).stopRows <= plan(h, content(short)).stopRows)
    }

    @Test fun narrowerWidgetNeverFitsMore() {
        for (h in sweep) assertTrue("h=$h", plan(h, content(long), w = 220f).stopRows <= plan(h, content(long), w = 330f).stopRows)
    }

    @Test fun staleSuffixThatWrapsTheHeaderCostsRoomButNeverBreaks() {
        val stale = content(updated = "Updated 5:16 PM \u00B7 May be outdated, refresh to update it")
        for (h in sweep) assertTrue("h=$h", plan(h, stale).stopRows <= plan(h, content()).stopRows)
    }

    @Test fun aHugeBadgeIsCappedLikeTheLayoutDoes() {
        val sentence = "NO BUSES ARE RUNNING ON THIS ROUTE TODAY."
        val a = content().copy(badgeText = sentence)
        val b = content().copy(badgeText = sentence + sentence)
        for (h in sweep) assertEquals("h=$h", plan(h, a), plan(h, b))
    }

    @Test fun chineseNamesWrapByCharacter() {
        val cn = "\u56FE\u4E66\u9986\u5E0C\u5C14\u9AD8\u7EA7\u5B66\u5E7F\u573A\u5317\u4FA7\u5927\u95E8\u7B49\u5019\u533A"
        assertEquals(2, BusWidgetCapacity.lineCount(cn, 11.5f, 1f, false, 120f, 2))
        assertEquals(1, BusWidgetCapacity.lineCount("\u56FE\u4E66\u9986", 11.5f, 1f, false, 120f, 2))
    }

    // ---- text wrapping primitives ----------------------------------------

    @Test fun lineCountBasics() {
        assertEquals(1, BusWidgetCapacity.lineCount("", 12f, 1f, false, 200f, 2))
        assertEquals(1, BusWidgetCapacity.lineCount("Canselori", 11.5f, 1f, false, 200f, 2))
        assertEquals(2, BusWidgetCapacity.lineCount(long[1], 11.5f, 1f, false, 150f, 2))
    }

    @Test fun lineCountIsClampedLikeEllipsizedText() {
        val absurd = long.joinToString(" ")
        assertEquals(2, BusWidgetCapacity.lineCount(absurd, 11.5f, 1f, false, 150f, 2))
        assertEquals(3, BusWidgetCapacity.lineCount(absurd, 11.5f, 1f, false, 150f, 3))
    }

    @Test fun aSingleWordLongerThanTheLineBreaksMidWord() {
        assertEquals(2, BusWidgetCapacity.lineCount("Supercalifragilisticexpialidocious", 11.5f, 1f, false, 120f, 2))
    }

    @Test fun noRoomAtAllAssumesTheWorst() {
        assertEquals(2, BusWidgetCapacity.lineCount("Hello", 12f, 1f, false, 0f, 2))
        assertEquals(2, BusWidgetCapacity.lineCount("Hello", 12f, 1f, false, -50f, 2))
    }

    @Test fun textWidthGrowsWithFontScaleAndBold() {
        val regular = BusWidgetCapacity.textWidth("Dewan Ilmu", 11.5f, 1f, bold = false)
        assertTrue(BusWidgetCapacity.textWidth("Dewan Ilmu", 11.5f, 1.3f, bold = false) > regular)
        assertTrue(BusWidgetCapacity.textWidth("Dewan Ilmu", 11.5f, 1f, bold = true) > regular)
    }

    @Test fun tamilTextUsesWiderGlyphsAndTallerLineHeight() {
        val tamil = "\u0B9A\u0BC7\u0BB5\u0BC8 \u0B87\u0BB2\u0BCD\u0BB2\u0BC8" // "சேவை இல்லை"
        val latin = "abcdefghij"
        assertTrue(
            BusWidgetCapacity.textWidth(tamil, 12f, 1f, bold = false) >
                BusWidgetCapacity.textWidth(latin, 12f, 1f, bold = false),
        )
        assertTrue(
            BusWidgetCapacity.lineHeightFor(tamil, 12f, 1f) >
                BusWidgetCapacity.lineHeightFor(latin, 12f, 1f),
        )
    }

    @Test fun withExactSizesCapsAtMaxAndIgnoresTinyEntries() {
        val fixed = BusWidgetSizeSelector.RESPONSIVE_SIZES
        assertTrue(fixed.size <= BusWidgetCapacity.MAX_RESPONSIVE_SIZES)
        val merged = BusWidgetCapacity.withExactSizes(fixed, listOf(10f to 10f, 305f to 155f, 275f to 135f))
        assertEquals(BusWidgetCapacity.MAX_RESPONSIVE_SIZES, merged.size)
        assertTrue((305f to 155f) in merged)
        assertTrue((275f to 135f) in merged)
        assertFalse((10f to 10f) in merged)
    }
}
