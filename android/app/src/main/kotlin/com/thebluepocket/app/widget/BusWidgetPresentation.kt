package com.thebluepocket.app.widget

/** What the widget says, independent of how big it is; [BusWidgetBinder] draws it. */
internal data class StopRowData(val name: String, val time: String)

/** The bus that follows the one on the card, shown as its own highlighted row. */
internal data class BusRowData(val label: String, val time: String, val isNextBus: Boolean)

internal sealed interface Body {
    /** A full sentence replaces the stop list (no service / ended / starts later / Friday break). */
    data class Status(val message: String) : Body

    /** The live card: countdown to the next stop, then the stops after it and the next bus. */
    data class Live(
        val caption: String,
        val stopName: String,
        /** "10:45 AM · Arriving in 4 min". */
        val etaLine: String,
        /** "4 min" / "Now": the countdown alone, for layouts too small for [etaLine]. */
        val shortEta: String,
        val rows: List<StopRowData>,
        val bus: BusRowData?,
    ) : Body

    /** Header only: nothing left to say (defensive) or no snapshot yet. */
    object Blank : Body
}

internal data class Presentation(
    val routeName: String,
    val badgeText: String,
    val badgeTone: String,
    val updatedText: String,
    val staleSuffix: String,
    val isStale: Boolean,
    val refreshLabel: String,
    val body: Body,
    val nextTargetMs: Long?,
) {
    /** What [BusWidgetCapacity] needs to size the FULL layout; a status sentence stands in for the headline. */
    fun capacityContent(): BusWidgetCapacity.Content = when (body) {
        is Body.Live -> BusWidgetCapacity.Content(
            routeName, updatedText, badgeText, body.caption, body.stopName,
            body.rows.map { it.name to it.time }, body.bus != null,
        )
        is Body.Status -> BusWidgetCapacity.Content(
            routeName, updatedText, badgeText, "", body.message, emptyList(), false,
        )
        is Body.Blank -> BusWidgetCapacity.Content(
            routeName, updatedText, badgeText, "", "", emptyList(), false,
        )
    }

    /** TalkBack text for what is actually drawn. */
    fun describe(shownRows: List<StopRowData>, shownBus: BusRowData?): String {
        val parts = mutableListOf(routeName, badgeText)
        when (body) {
            is Body.Status -> if (body.message.isNotEmpty()) parts.add(body.message)
            is Body.Live -> {
                parts.add("${body.caption} ${body.stopName}. ${body.etaLine}")
                shownRows.forEach { parts.add("${it.name} ${it.time}") }
                if (shownBus != null) parts.add("${shownBus.label} ${shownBus.time}")
            }
            is Body.Blank -> Unit
        }
        parts.add(updatedText)
        return parts.joinToString(". ")
    }
}
