package fr.octo.ecotp.data

import android.content.Context
import kotlinx.serialization.builtins.ListSerializer
import kotlinx.serialization.json.Json
import java.io.File

/**
 * Étape 9 : les événements ne partent plus un par un. Ils sont ajoutés à un fichier local,
 * puis envoyés en un seul lot par [AnalyticsWorker], en Wi-Fi et en charge.
 */
class Analytics(private val context: Context) {
    private val file = File(context.filesDir, "analytics-events.json")
    private val serializer = ListSerializer(AnalyticsEvent.serializer())

    fun screenView(screen: String) {
        synchronized(this) {
            write(read() + AnalyticsEvent(event = "screen_view", screen = screen))
        }
        AnalyticsWorker.schedule(context)
    }

    /** Événements en attente d'envoi, dans l'ordre. */
    fun pending(): List<AnalyticsEvent> = synchronized(this) { read() }

    /** Retire les [count] premiers événements, envoyés avec succès. */
    fun acknowledge(count: Int) = synchronized(this) {
        val rest = read().drop(count)
        if (rest.isEmpty()) file.delete() else write(rest)
    }

    private fun read(): List<AnalyticsEvent> {
        if (!file.exists()) return emptyList()
        return runCatching { Json.decodeFromString(serializer, file.readText()) }.getOrDefault(emptyList())
    }

    private fun write(events: List<AnalyticsEvent>) {
        file.writeText(Json.encodeToString(serializer, events))
    }
}
