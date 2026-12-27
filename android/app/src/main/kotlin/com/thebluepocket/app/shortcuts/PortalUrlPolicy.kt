package com.thebluepocket.app.shortcuts

import java.net.URI
import java.util.Locale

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

    fun isAllowed(raw: String?): Boolean = normalizeAllowed(raw) != null

    /** Returns the trimmed URL when it passes policy checks, or null otherwise. */
    fun normalizeAllowed(raw: String?): String? {
        if (raw.isNullOrBlank()) return null
        val trimmed = raw.trim()
        if (trimmed.isEmpty() || trimmed.length > MAX_URL_LENGTH) return null

        val uri = try {
            URI(trimmed)
        } catch (_: Exception) {
            return null
        }

        if (!"https".equals(uri.scheme, ignoreCase = true)) return null
        // Rejects "https://unimap.edu.my@evil.example/" and "https://@unimap.edu.my/".
        if (uri.rawUserInfo != null) return null
        if (uri.port != -1 && uri.port != 443) return null

        val host = uri.host?.lowercase(Locale.ROOT) ?: return null
        return if (host == ALLOWED_ROOT || host.endsWith(".$ALLOWED_ROOT")) trimmed else null
    }
}
