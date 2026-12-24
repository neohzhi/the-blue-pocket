package com.thebluepocket.app.timetable

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

/** JVM tests for [SharedTimetableChannel]'s authority stripping and self-provider guard. */
class SharedTimetableChannelTest {
    private val pkg = "com.thebluepocket.app"

    @Test fun rejectsOwnAuthorityWithOrWithoutUserIdPrefix() {
        assertTrue(SharedTimetableChannel.isOwnAuthority("$pkg.fileProvider.com.crazecoder.openfile", pkg))
        assertTrue(SharedTimetableChannel.isOwnAuthority("0@$pkg.fileProvider.com.crazecoder.openfile", pkg))
        assertTrue(SharedTimetableChannel.isOwnAuthority("10@${pkg.uppercase()}.fileProvider", pkg))
        assertTrue(SharedTimetableChannel.isOwnAuthority("0@", pkg))
        assertTrue(SharedTimetableChannel.isOwnAuthority(null, pkg))
        assertTrue(SharedTimetableChannel.isOwnAuthority("", pkg))
    }

    @Test fun allowsExternalAndCrossUserProviders() {
        assertFalse(SharedTimetableChannel.isOwnAuthority("com.google.android.apps.docs.storage", pkg))
        assertFalse(SharedTimetableChannel.isOwnAuthority("10@com.google.android.apps.docs.storage", pkg))
        assertEquals("com.google.android.apps.docs.storage", SharedTimetableChannel.stripUserIdPrefix("10@com.google.android.apps.docs.storage"))
        assertNull(SharedTimetableChannel.stripUserIdPrefix("0@"))
    }
}
