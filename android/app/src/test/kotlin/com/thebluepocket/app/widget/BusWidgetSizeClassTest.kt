package com.thebluepocket.app.widget

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

/** JVM tests for the layout selector. Properties, not exact breakpoints, so tuning stays cheap. */
class BusWidgetSizeClassTest {
    private fun content(route: String = "Route B", badge: String = "CURRENT BUS", stop: String = "PTSFP Library") =
        BusWidgetCapacity.Content(
            routeName = route, updatedText = "Updated 5:16 PM", badgeText = badge, captionText = "NEXT STOP",
            headlineStop = stop, rows = listOf("Lecture Hall (DK)" to "5:25 PM", "Main Gate" to "5:32 PM"),
            hasBusRow = true,
        )

    private fun select(w: Float, h: Float, fs: Float = 1f, c: BusWidgetCapacity.Content? = content()) =
        BusWidgetSizeSelector.select(w, h, fs, c)

    @Test fun twoCellsWideIsAlwaysATile() {
        for (h in listOf(40f, 60f, 110f, 250f)) assertEquals("h=$h", BusWidgetSizeClass.TILE, select(110f, h))
    }

    @Test fun oneRowHighAndWideIsAStrip() {
        for (w in listOf(180f, 250f, 320f, 400f)) assertEquals("w=$w", BusWidgetSizeClass.STRIP, select(w, 50f))
    }

    @Test fun aRoomyFourByTwoIsFull() {
        assertEquals(BusWidgetSizeClass.FULL, select(330f, 160f))
        assertEquals(BusWidgetSizeClass.FULL, select(BusWidgetCapacity.FALLBACK_WIDTH_DP, BusWidgetCapacity.FALLBACK_HEIGHT_DP))
    }

    @Test fun theDeclaredDefaultSizeNoLongerClipsItFallsBackToAStrip() {
        // 250x110dp used to render a clipped FULL layout (header + headline need ~132dp).
        assertEquals(BusWidgetSizeClass.STRIP, select(250f, 110f))
    }

    @Test fun fullIsNeverChosenWhenItsHeaderAndHeadlineDoNotFit() {
        for (w in listOf(150f, 200f, 250f, 330f, 450f)) for (h in (30..500 step 10).map { it.toFloat() }) {
            for (fs in listOf(1f, 1.3f, 2f)) {
                if (select(w, h, fs) == BusWidgetSizeClass.FULL) {
                    assertTrue("w=$w h=$h fs=$fs", BusWidgetCapacity.plan(w, h, fs, content()).spareDp >= 0f)
                }
            }
        }
    }

    @Test fun tallerOrWiderNeverTurnsFullIntoACompactLayout() {
        for (fs in listOf(1f, 1.3f)) {
            for (w in listOf(250f, 330f, 450f)) {
                var wasFull = false
                for (h in (40..500 step 5).map { it.toFloat() }) {
                    val full = select(w, h, fs) == BusWidgetSizeClass.FULL
                    assertTrue("full lost at w=$w h=$h fs=$fs", full || !wasFull)
                    wasFull = full
                }
            }
        }
    }

    @Test fun hugeSystemFontFallsBackInsteadOfClipping() {
        assertEquals(BusWidgetSizeClass.FULL, select(330f, 160f, 1f))
        assertTrue(select(330f, 160f, 2f) != BusWidgetSizeClass.FULL)
    }

    @Test fun aHeaderThatLeavesNoRoomForTheRouteNameIsNotFull() {
        val c = content(route = "Route B", badge = "A VERY LONG BADGE LABEL")
        assertTrue(select(260f, 300f, 1f, c) != BusWidgetSizeClass.FULL)
    }

    @Test fun tallAndNarrowUsesATileNotAWastefulStrip() {
        assertEquals(BusWidgetSizeClass.TILE, select(180f, 180f))
        assertEquals(BusWidgetSizeClass.STRIP, select(180f, 60f))
    }

    @Test fun emptyStateIsFullOnlyWhenItHasRoom() {
        assertEquals(BusWidgetSizeClass.FULL, select(320f, 160f, c = null))
        assertEquals(BusWidgetSizeClass.STRIP, select(320f, 60f, c = null))
        assertEquals(BusWidgetSizeClass.TILE, select(110f, 110f, c = null))
    }

    @Test fun unknownSizeIsTreatedAsAFourByTwoCell() {
        assertEquals(
            select(BusWidgetCapacity.FALLBACK_WIDTH_DP, BusWidgetCapacity.FALLBACK_HEIGHT_DP),
            select(0f, 0f),
        )
    }

    // ---- tile -------------------------------------------------------------

    @Test fun tileAlwaysKeepsTheCountdownAndOnlyEverAddsWithHeight() {
        for (fs in listOf(1f, 1.5f)) {
            var prev = BusWidgetSizeSelector.tilePlan(20f, fs)
            for (h in (20..400 step 2).map { it.toFloat() }) {
                val cur = BusWidgetSizeSelector.tilePlan(h, fs)
                assertTrue("title lost at h=$h", cur.showTitle || !prev.showTitle)
                assertTrue("header lost at h=$h", cur.showHeader || !prev.showHeader)
                assertTrue("lines shrank at h=$h", cur.titleLines >= prev.titleLines)
                if (cur.showHeader) assertTrue(cur.showTitle)
                prev = cur
            }
        }
    }

    @Test fun twoByOneTileShowsCountdownAndStopNameButNoRouteRow() {
        val p = BusWidgetSizeSelector.tilePlan(60f, 1f)
        assertTrue(p.showTitle)
        assertFalse(p.showHeader)
    }

    @Test fun aVeryShortTileKeepsOnlyTheCountdown() {
        val p = BusWidgetSizeSelector.tilePlan(40f, 1f)
        assertFalse(p.showTitle)
        assertEquals(0, p.titleLines)
    }

    @Test fun twoByTwoTileShowsEverything() {
        val p = BusWidgetSizeSelector.tilePlan(110f, 1f)
        assertTrue(p.showHeader)
        assertEquals(2, p.titleLines)
    }

    @Test fun biggerFontNeverFitsMoreInATile() {
        for (h in (20..300 step 4).map { it.toFloat() }) {
            val a = BusWidgetSizeSelector.tilePlan(h, 1f)
            val b = BusWidgetSizeSelector.tilePlan(h, 1.6f)
            assertTrue("h=$h", b.titleLines <= a.titleLines)
            assertTrue("h=$h", a.showHeader || !b.showHeader)
        }
    }

    // ---- strip ------------------------------------------------------------

    @Test fun stripSpendsSpareHeightOnTheTitleBeforeTheSubtitle() {
        val roomy = BusWidgetSizeSelector.stripPlan(320f, 80f, 1f)
        assertEquals(2, roomy.titleLines)
        assertTrue(roomy.showSubtitle)
        val mid = BusWidgetSizeSelector.stripPlan(320f, 50f, 1f)
        assertEquals(2, mid.titleLines)
        assertFalse(mid.showSubtitle)
        val short = BusWidgetSizeSelector.stripPlan(320f, 36f, 1f)
        assertEquals(1, short.titleLines)
        assertFalse(short.showSubtitle)
    }

    @Test fun stripNeverNeedsMoreHeightThanItHas() {
        for (fs in listOf(1f, 1.3f, 2f)) for (h in (30..200 step 2).map { it.toFloat() }) {
            val p = BusWidgetSizeSelector.stripPlan(320f, h, fs)
            val need = 16f + p.titleLines * BusWidgetCapacity.lineHeight(12f, fs) +
                (if (p.showSubtitle) BusWidgetCapacity.lineHeight(10f, fs) else 0f)
            assertTrue("h=$h fs=$fs", p.titleLines == 1 && !p.showSubtitle || need <= h)
        }
    }

    @Test fun stripHidesTheSubtitleWhenNarrow() {
        assertFalse(BusWidgetSizeSelector.stripPlan(180f, 120f, 1f).showSubtitle)
    }

    @Test fun stripWrapsALongRouteNameToTwoLinesWhenTheCellIsTallEnough() {
        val route = "Route A · Main Campus to Pauh Putra Campus · NEXT BUS"
        val tall = BusWidgetSizeSelector.stripPlan(250f, 70f, 1f, "PTSFP Library", route, "4 min")
        assertTrue(tall.showSubtitle)
        assertEquals(1, tall.titleLines)
        assertEquals(2, tall.subtitleLines)
    }

    @Test fun stripKeepsTheRouteOnOneLineWhenItFitsOrHeightIsShort() {
        val short = BusWidgetSizeSelector.stripPlan(250f, 70f, 1f, "PTSFP Library", "Route B · NEXT BUS", "4 min")
        assertEquals(1, short.subtitleLines)
        val cramped = BusWidgetSizeSelector.stripPlan(
            250f, 44f, 1f, "PTSFP Library", "Route A · Main Campus to Pauh Putra Campus · NEXT BUS", "4 min",
        )
        assertEquals(1, cramped.subtitleLines)
    }

    @Test fun textAwareStripNeverNeedsMoreHeightThanItHas() {
        val route = "Route A · Main Campus to Pauh Putra Campus · NEXT BUS"
        val stop = "Dewan Besar Library Pusat Pengajian Kejuruteraan"
        for (fs in listOf(1f, 1.3f, 2f)) for (h in (30..200 step 2).map { it.toFloat() }) {
            val p = BusWidgetSizeSelector.stripPlan(250f, h, fs, stop, route, "4 min")
            val need = 16f + p.titleLines * BusWidgetCapacity.lineHeight(12f, fs) +
                (if (p.showSubtitle) p.subtitleLines * BusWidgetCapacity.lineHeight(10f, fs) else 0f)
            assertTrue("h=$h fs=$fs", (p.titleLines == 1 && !p.showSubtitle) || need <= h)
        }
    }

    @Test fun stripPlanUsesProvidedValueSpForStatusBadges() {
        val msg = "Service is paused for Friday prayers"
        val badge = "CURRENT BUS"
        val asCountdown = BusWidgetSizeSelector.stripPlan(250f, 60f, 1f, msg, "Route B", badge, valueSp = 18f)
        val asBadge = BusWidgetSizeSelector.stripPlan(250f, 60f, 1f, msg, "Route B", badge, valueSp = 12f)
        assertTrue(asBadge.titleLines <= asCountdown.titleLines)
    }

    @Test fun tileEmptyLinesNeverClipsShortCellsAndScalesWithFont() {
        assertEquals(1, BusWidgetSizeSelector.tileEmptyLines(40f, 1f))
        assertTrue(BusWidgetSizeSelector.tileEmptyLines(110f, 1f) >= 2)
        assertTrue(
            BusWidgetSizeSelector.tileEmptyLines(60f, 2f) <=
                BusWidgetSizeSelector.tileEmptyLines(60f, 1f),
        )
    }
}
