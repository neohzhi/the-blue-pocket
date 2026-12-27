package com.thebluepocket.app.shortcuts

import android.annotation.TargetApi
import android.content.Context
import android.content.Intent
import android.content.pm.ShortcutInfo
import android.content.pm.ShortcutManager
import android.graphics.BitmapFactory
import android.graphics.drawable.Icon
import android.net.Uri
import android.os.Build
import com.thebluepocket.app.PortalShortcutActivity

/** One portal link as sent from Dart. [iconPng] is a full-bleed square, rendered by Flutter. */
internal class PortalShortcutSpec(
    val id: String,
    val label: String,
    val longLabel: String,
    val url: String,
    val iconPng: ByteArray,
) {
    companion object {
        private val ID_PATTERN = Regex("^[a-z0-9_]{1,40}$")

        /** Returns null for anything malformed or not on the URL allow-list. */
        fun fromMap(map: Map<*, *>?): PortalShortcutSpec? {
            if (map == null) return null
            val id = map["id"] as? String ?: return null
            val label = (map["label"] as? String)?.trim().orEmpty()
            val longLabel = (map["longLabel"] as? String)?.trim().orEmpty()
            val url = map["url"] as? String
            val icon = map["iconPng"] as? ByteArray
            if (!ID_PATTERN.matches(id) || label.isEmpty() || icon == null) return null
            val normalizedUrl = PortalUrlPolicy.normalizeAllowed(url) ?: return null
            return PortalShortcutSpec(id, label, longLabel.ifEmpty { label }, normalizedUrl, icon)
        }
    }
}

/**
 * Thin wrapper over the framework [ShortcutManager] (API 25/26, so no extra dependency).
 *
 * Everything here is user-initiated or a refresh of something the user already has:
 *  - [requestPin] only ever shows the system "Add to Home screen" confirmation dialog;
 *    nothing is placed without the user tapping Add.
 *  - [sync] refreshes labels/URLs of shortcuts that already exist, disables pinned ones the
 *    app no longer offers, and publishes the long-press (dynamic) shortcuts.
 *
 * Pinning is limited to API 26+, where the framework's own confirmation flow exists. Below
 * that the only way is the legacy INSTALL_SHORTCUT broadcast, which adds icons silently and
 * needs an extra permission, so the feature is deliberately reported as unsupported there.
 */
@TargetApi(Build.VERSION_CODES.O)
internal object PortalShortcuts {
    const val CHANNEL = "com.thebluepocket.app/portal_shortcuts"
    const val ACTION_OPEN = "com.thebluepocket.app.action.OPEN_PORTAL"

    private const val ID_PREFIX = "portal_"
    private const val MAX_DYNAMIC = 4

    private fun manager(ctx: Context): ShortcutManager? =
        ctx.getSystemService(ShortcutManager::class.java)

    fun isPinSupported(ctx: Context): Boolean =
        manager(ctx)?.isRequestPinShortcutSupported == true

    /** Shows the system confirmation dialog. True means the request was handed to the launcher. */
    fun requestPin(ctx: Context, spec: PortalShortcutSpec): Boolean {
        val sm = manager(ctx) ?: return false
        if (!sm.isRequestPinShortcutSupported) return false
        return sm.requestPinShortcut(build(ctx, spec, rank = null), null)
    }

    /** Ids (without the internal prefix) of this app's portal shortcuts currently on a home screen. */
    fun pinnedIds(ctx: Context): List<String> {
        val sm = manager(ctx) ?: return emptyList()
        return sm.pinnedShortcuts
            .filter { it.isEnabled && it.id.startsWith(ID_PREFIX) }
            .map { it.id.removePrefix(ID_PREFIX) }
    }

    /**
     * Brings existing shortcuts in line with the current app version and language.
     * Returns false when nothing could be applied (e.g. rate-limited), so Dart retries next launch.
     */
    fun sync(
        ctx: Context,
        specs: List<PortalShortcutSpec>,
        dynamicIds: List<String>,
        disabledMessage: String,
    ): Boolean {
        val sm = manager(ctx) ?: return false
        val byId = specs.associateBy { ID_PREFIX + it.id }
        // Decode each PNG once per sync so dynamic shortcuts reuse the same Icon.
        val icons = specs.associate { spec ->
            spec.id to BitmapFactory.decodeByteArray(spec.iconPng, 0, spec.iconPng.size)
                ?.let(Icon::createWithAdaptiveBitmap)
        }

        // 1. Refresh pinned / dynamic shortcuts that already exist (unknown ids are ignored).
        var ok = specs.isEmpty() || sm.updateShortcuts(specs.map { build(ctx, it, icons[it.id], rank = null) })

        // 2. Pinned shortcuts for links this version no longer offers stop working visibly
        //    (greyed out, with an explanation) instead of silently opening nothing.
        val stale = sm.pinnedShortcuts
            .map { it.id }
            .filter { it.startsWith(ID_PREFIX) && it !in byId }
        if (stale.isNotEmpty()) {
            sm.disableShortcuts(stale, disabledMessage)
        }

        // 3. Long-press menu on the app icon.
        val limit = minOf(MAX_DYNAMIC, sm.maxShortcutCountPerActivity)
        val dynamic = dynamicIds
            .mapNotNull { byId[ID_PREFIX + it] }
            .take(limit)
            .mapIndexed { index, spec -> build(ctx, spec, icons[spec.id], rank = index) }
        ok = sm.setDynamicShortcuts(dynamic) && ok

        return ok
    }

    private fun build(
        ctx: Context,
        spec: PortalShortcutSpec,
        icon: Icon? = BitmapFactory.decodeByteArray(spec.iconPng, 0, spec.iconPng.size)
            ?.let(Icon::createWithAdaptiveBitmap),
        rank: Int?,
    ): ShortcutInfo {
        val intent = Intent(ctx, PortalShortcutActivity::class.java)
            .setAction(ACTION_OPEN)
            .setData(Uri.parse(spec.url))

        val builder = ShortcutInfo.Builder(ctx, ID_PREFIX + spec.id)
            .setShortLabel(spec.label)
            .setLongLabel(spec.longLabel)
            .setIntent(intent)

        // Full-bleed bitmap: the launcher applies its own mask, so the icon matches the user's
        // icon shape. If decoding fails the launcher falls back to the app icon.
        icon?.let(builder::setIcon)
        if (rank != null) builder.setRank(rank)
        return builder.build()
    }
}
