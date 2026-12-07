package fr.octo.ecotp.data

import android.content.Context
import coil3.ImageLoader
import coil3.intercept.Interceptor
import coil3.network.okhttp.OkHttpNetworkFetcherFactory
import coil3.request.CachePolicy
import coil3.request.ImageResult
import io.ktor.client.HttpClient
import io.ktor.client.engine.okhttp.OkHttp
import io.ktor.client.plugins.contentnegotiation.ContentNegotiation
import io.ktor.serialization.kotlinx.json.json
import kotlinx.serialization.json.Json
import okhttp3.OkHttpClient

/** Construit les clients réseau de l'app. Un seul OkHttpClient, partagé par Ktor et Coil, pour tout compter. */
class AppGraph(context: Context) {
    val counter = NetworkCounter()

    // Étape 0 : pas de Cache OkHttp.
    private val okHttp = OkHttpClient.Builder()
        .eventListener(CountingEventListener(counter))
        .build()

    // Étape 0 : pas de HttpCache Ktor.
    private val http = HttpClient(OkHttp) {
        engine { preconfigured = okHttp }
        expectSuccess = true
        install(ContentNegotiation) { json(Json { ignoreUnknownKeys = true }) }
        install(requestCounterPlugin(counter))
    }

    // Étape 0 : caches mémoire et disque de Coil désactivés.
    val imageLoader = ImageLoader.Builder(context)
        .components {
            add(OkHttpNetworkFetcherFactory(callFactory = { okHttp }))
            add(ImageRequestCounter(counter))
        }
        .memoryCache(null)
        .diskCache(null)
        .memoryCachePolicy(CachePolicy.DISABLED)
        .diskCachePolicy(CachePolicy.DISABLED)
        .build()

    val api = Api(http)
    val analytics = Analytics(api)
}

/** Intercepteur Coil : compte chaque image demandée par l'app, avant les caches de Coil. */
private class ImageRequestCounter(private val counter: NetworkCounter) : Interceptor {
    override suspend fun intercept(chain: Interceptor.Chain): ImageResult {
        if (chain.request.data is String) counter.onAppRequest()
        return chain.proceed()
    }
}
