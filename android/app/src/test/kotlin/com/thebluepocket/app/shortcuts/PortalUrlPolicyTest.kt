package com.thebluepocket.app.shortcuts

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.util.Locale

/** JVM tests: `./gradlew testDebugUnitTest`. */
class PortalUrlPolicyTest {

    @Test
    fun allowsUnimapPortalsOverHttps() {
        listOf(
            "https://urlearn.unimap.edu.my/",
            "https://osi.unimap.edu.my/OSI_V2/login.jsp",
            "https://coursepreregdeg.unimap.edu.my/SPOPREDEG/SPO_login.jsp",
            "https://www.unimap.edu.my/index.php/en/",
            "https://UNIMAP.edu.my",
            "https://urlearn.unimap.edu.my:443/",
        ).forEach { assertTrue(it, PortalUrlPolicy.isAllowed(it)) }
    }

    @Test
    fun rejectsEverythingElse() {
        listOf(
            null,
            "",
            "   ",
            "http://urlearn.unimap.edu.my/",                 // not https
            "tel:999",
            "javascript:alert(1)",
            "intent://urlearn.unimap.edu.my/#Intent;end",
            "https://evil.example/",
            "https://unimap.edu.my.evil.example/",           // suffix trick
            "https://notunimap.edu.my/",                     // not a subdomain
            "https://unimap.edu.my@evil.example/",           // userinfo trick
            "https://@unimap.edu.my/",                       // empty userinfo trick
            "https://urlearn.unimap.edu.my:8443/",           // odd port
            "https://urlearn.unimap.edu.my./",               // trailing dot
            "not a url",
            "https://" + "a".repeat(2100) + ".unimap.edu.my/",
        ).forEach { assertFalse(it.toString(), PortalUrlPolicy.isAllowed(it)) }
    }

    @Test
    fun specParsingRequiresValidFields() {
        val png = byteArrayOf(1, 2, 3)
        val good = mapOf(
            "id" to "urlearn",
            "label" to "URLearn",
            "longLabel" to "",
            "url" to "https://urlearn.unimap.edu.my/",
            "iconPng" to png,
        )

        val spec = PortalShortcutSpec.fromMap(good)
        assertNotNull(spec)
        assertEquals("URLearn", spec!!.longLabel) // falls back to the short label

        assertEquals("https://urlearn.unimap.edu.my/", PortalUrlPolicy.normalizeAllowed("  https://urlearn.unimap.edu.my/  "))
        assertNull(PortalUrlPolicy.normalizeAllowed("https://@unimap.edu.my/"))
        assertNull(PortalShortcutSpec.fromMap(null))
        assertNull(PortalShortcutSpec.fromMap(good + ("id" to "Bad Id!")))
        assertNull(PortalShortcutSpec.fromMap(good + ("label" to "  ")))
        assertNull(PortalShortcutSpec.fromMap(good + ("url" to "https://evil.example/")))
        assertNull(PortalShortcutSpec.fromMap(good - "iconPng"))
    }

    @Test
    fun hostMatchingIsLocaleIndependentUnderTurkishLocale() {
        val previous = Locale.getDefault()
        try {
            Locale.setDefault(Locale.forLanguageTag("tr-TR"))
            assertTrue(PortalUrlPolicy.isAllowed("https://UNIMAP.edu.my"))
            assertTrue(PortalUrlPolicy.isAllowed("https://OSI.UNIMAP.EDU.MY/"))
        } finally {
            Locale.setDefault(previous)
        }
    }
}
