package com.thebluepocket.app

import android.app.Activity
import android.content.ActivityNotFoundException
import android.net.Uri
import android.os.Bundle
import android.widget.Toast
import androidx.browser.customtabs.CustomTabColorSchemeParams
import androidx.browser.customtabs.CustomTabsIntent
import com.thebluepocket.app.shortcuts.PortalShortcuts
import com.thebluepocket.app.shortcuts.PortalUrlPolicy

/**
 * Invisible trampoline behind every portal shortcut. It never shows UI and never starts the
 * Flutter engine: it validates the URL, opens it in a Chrome Custom Tab (falling back to the
 * default browser) and finishes. That keeps shortcut taps fast and means a user can reach
 * URLearn & co. without the app launching at all.
 *
 * Not exported: only the launcher (acting through ShortcutManager) can start it.
 */
class PortalShortcutActivity : Activity() {

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)

        val normalizedUrl = if (intent?.action == PortalShortcuts.ACTION_OPEN) {
            PortalUrlPolicy.normalizeAllowed(intent?.dataString)
        } else {
            null
        }

        if (normalizedUrl != null) openInBrowser(Uri.parse(normalizedUrl)) else showFailure()

        // Finishing here (before the browser is on screen) leaves no empty app screen behind
        // and makes Back from the browser return to wherever the user was.
        finish()
    }

    private fun openInBrowser(uri: Uri) {
        val tabs = CustomTabsIntent.Builder()
            .setShowTitle(true)
            .setShareState(CustomTabsIntent.SHARE_STATE_ON)
            .setUrlBarHidingEnabled(true)
            .setDefaultColorSchemeParams(
                CustomTabColorSchemeParams.Builder().setToolbarColor(TOOLBAR_COLOR).build(),
            )
            .build()

        try {
            tabs.launchUrl(this, uri)
        } catch (_: ActivityNotFoundException) {
            // No browser installed or enabled.
            showFailure()
        } catch (_: SecurityException) {
            // Restricted/work-profile browser policy blocked launching.
            showFailure()
        }
    }

    private fun showFailure() {
        Toast.makeText(this, R.string.portal_shortcut_open_failed, Toast.LENGTH_SHORT).show()
    }

    private companion object {
        /** UniMapColors.primaryBlue, so the browser toolbar matches the in-app custom tab. */
        const val TOOLBAR_COLOR = 0xFF2B4C7E.toInt()
    }
}
