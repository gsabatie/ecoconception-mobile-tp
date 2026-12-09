package fr.octo.ecotp.data

import android.content.Context
import io.ktor.client.HttpClient
import io.ktor.client.engine.okhttp.OkHttp
import io.ktor.client.plugins.cache.HttpCache
import io.ktor.client.plugins.cache.storage.FileStorage
import io.ktor.client.plugins.contentnegotiation.ContentNegotiation
import io.ktor.serialization.kotlinx.json.json
import kotlinx.serialization.json.Json
import okhttp3.OkHttpClient
import java.io.File

/** Construit le client réseau de l'app : Ktor sur OkHttp, instrumenté pour le compteur du bandeau. */
class AppGraph(context: Context) {
    val counter = NetworkCounter()

    private val okHttp = OkHttpClient.Builder()
        .eventListener(CountingEventListener(counter))
        .build()

    // Étape 3 : HttpCache de Ktor sur disque (survit au redémarrage de l'app). Il envoie If-None-Match
    // avec l'ETag reçu quand une réponse a expiré, et réutilise sa copie si le serveur répond 304.
    private val http = HttpClient(OkHttp) {
        engine { preconfigured = okHttp }
        expectSuccess = true
        install(ContentNegotiation) { json(Json { ignoreUnknownKeys = true }) }
        install(requestCounterPlugin(counter))
        install(HttpCache) {
            publicStorage(FileStorage(File(context.cacheDir, "http_cache")))
        }
    }

    val api = Api(http)
}
