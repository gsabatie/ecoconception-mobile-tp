package fr.octo.ecotp.data

import android.content.Context
import coil3.ImageLoader
import coil3.disk.DiskCache
import coil3.memory.MemoryCache
import coil3.intercept.Interceptor
import coil3.network.okhttp.OkHttpNetworkFetcherFactory
import coil3.request.CachePolicy
import coil3.request.ImageResult
import io.ktor.client.HttpClient
import io.ktor.client.engine.okhttp.OkHttp
import io.ktor.client.plugins.cache.HttpCache
import io.ktor.client.plugins.cache.storage.FileStorage
import io.ktor.client.plugins.contentnegotiation.ContentNegotiation
import io.ktor.serialization.kotlinx.json.json
import kotlinx.serialization.json.Json
import okhttp3.OkHttpClient
import okio.Path.Companion.toOkioPath
import java.io.File

/** Construit les clients réseau de l'app. Un seul OkHttpClient, partagé par Ktor et Coil, pour tout compter. */
class AppGraph(context: Context) {
    val counter = NetworkCounter()

    // Étape 0 : pas de Cache OkHttp.
    private val okHttp = OkHttpClient.Builder()
        .eventListener(CountingEventListener(counter))
        .build()

    // Étape 3 : HttpCache Ktor sur disque, qui survit au redémarrage de l'app.
    private val http = HttpClient(OkHttp) {
        engine { preconfigured = okHttp }
        expectSuccess = true
        install(ContentNegotiation) { json(Json { ignoreUnknownKeys = true }) }
        install(requestCounterPlugin(counter))
        install(HttpCache) {
            publicStorage(FileStorage(File(context.cacheDir, "http_cache")))
        }
    }

    // Étape 3 : caches mémoire et disque de Coil (100 Mo).
    val imageLoader = ImageLoader.Builder(context)
        .components {
            add(OkHttpNetworkFetcherFactory(callFactory = { okHttp }))
            add(ImageRequestCounter(counter))
        }
        .memoryCache { MemoryCache.Builder().maxSizePercent(context, 0.25).build() }
        .diskCache {
            DiskCache.Builder()
                .directory(context.cacheDir.resolve("image_cache").toOkioPath())
                .maxSizeBytes(100L * 1024 * 1024)
                .build()
        }
        .memoryCachePolicy(CachePolicy.ENABLED)
        .diskCachePolicy(CachePolicy.ENABLED)
        .build()

    val api = Api(http)
    val analytics = Analytics(context)
}

/** Intercepteur Coil : compte chaque image demandée par l'app, avant les caches de Coil. */
private class ImageRequestCounter(private val counter: NetworkCounter) : Interceptor {
    override suspend fun intercept(chain: Interceptor.Chain): ImageResult {
        if (chain.request.data is String) counter.onAppRequest()
        return chain.proceed()
    }
}
