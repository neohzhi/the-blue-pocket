package com.thebluepocket.app.widget

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

/** Guards the widget pill against showing an untranslated i18n key (e.g. on weekends). */
class BusWidgetBadgeLabelTest {

    @Test
    fun rawKeysAreDetected() {
        assertTrue(BusWidgetFormat.looksLikeRawKey("widget_badge_no_service"))
        assertTrue(BusWidgetFormat.looksLikeRawKey("transit_next_bus"))
    }

    @Test
    fun realLabelsAreNotFlagged() {
        listOf("No service", "Tiada servis", "无服务", "Next Bus", "Dihentikan Sementara", "ENDED", "")
            .forEach { assertFalse(it, BusWidgetFormat.looksLikeRawKey(it)) }
    }

    @Test
    fun usableLabelBlanksRawKeysOnly() {
        assertEquals("", BusWidgetFormat.usableLabel("widget_badge_no_service"))
        assertEquals("Next Bus", BusWidgetFormat.usableLabel("Next Bus"))
    }
}
