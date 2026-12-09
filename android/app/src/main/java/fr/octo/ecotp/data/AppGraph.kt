package fr.octo.ecotp.data

import io.ktor.client.HttpClient
import io.ktor.client.engine.okhttp.OkHttp
import io.ktor.client.plugins.cache.HttpCache
import io.ktor.client.plugins.contentnegotiation.ContentNegotiation
import io.ktor.serialization.kotlinx.json.json
import kotlinx.serialization.json.Json
import okhttp3.OkHttpClient

/** Construit le client réseau de l'app : Ktor sur OkHttp, instrumenté pour le compteur du bandeau. */
class AppGraph {
    val counter = NetworkCounter()

    private val okHttp = OkHttpClient.Builder()
        .eventListener(CountingEventListener(counter))
        .build()

    // Étape 1 : HttpCache de Ktor, en mémoire, qui respecte Cache-Control.
    private val http = HttpClient(OkHttp) {
        engine { preconfigured = okHttp }
        expectSuccess = true
        install(ContentNegotiation) { json(Json { ignoreUnknownKeys = true }) }
        install(requestCounterPlugin(counter))
        install(HttpCache)
    }

    val api = Api(http)
}
