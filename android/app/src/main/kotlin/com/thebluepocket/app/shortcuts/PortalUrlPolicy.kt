package com.thebluepocket.app.shortcuts

import java.net.URI

/**
 * The only URLs a portal shortcut may open.
 *
 * Shortcut intents are stored by the launcher and the URL travels in the intent, so the
 * trampoline ([PortalShortcutActivity]) never trusts it blindly: https only, on UniMAP's
 * own domain. This keeps the feature from ever becoming an open "launch any URL" gadget,
 * even if a launcher bug or a future change to the activity's export state exposed it.
 *
 * Pure Kotlin (java.net.URI, not android.net.Uri) so it runs in plain JVM unit tests.
 * Mirrored on the Dart side by `isPinnablePortalUrl` (portal_url_policy.dart).
 */
internal object PortalUrlPolicy {
    private const val ALLOWED_ROOT = "unimap.edu.my"
    private const val MAX_URL_LENGTH = 2048

    fun isAllowed(raw: String?): Boolean {
        if (raw.isNullOrBlank() || raw.length > MAX_URL_LENGTH) return false

        val uri = try {
            URI(raw.trim())
        } catch (_: Exception) {
            return false
        }

        if (!"https".equals(uri.scheme, ignoreCase = true)) return false
        // Rejects "https://unimap.edu.my@evil.example/" style tricks outright.
        if (uri.rawUserInfo != null) return false
        if (uri.port != -1 && uri.port != 443) return false

        val host = uri.host?.lowercase() ?: return false
        return host == ALLOWED_ROOT || host.endsWith(".$ALLOWED_ROOT")
    }
}
