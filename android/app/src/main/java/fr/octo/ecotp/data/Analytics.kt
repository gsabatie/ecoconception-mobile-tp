package fr.octo.ecotp.data

import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.launch

/** Étape 0 : chaque événement part immédiatement, en une requête. */
class Analytics(private val api: Api) {
    private val scope = CoroutineScope(SupervisorJob() + Dispatchers.IO)

    fun screenView(screen: String) {
        scope.launch {
            runCatching { api.sendAnalytics(AnalyticsEvent(event = "screen_view", screen = screen)) }
        }
    }
}
