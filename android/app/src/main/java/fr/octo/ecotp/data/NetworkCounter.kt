package fr.octo.ecotp.data

import io.ktor.client.plugins.api.createClientPlugin
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update
import okhttp3.Call
import okhttp3.EventListener
import okhttp3.Response

/**
 * Compteur affiché dans le bandeau de l'app.
 * - appRequests (X) : requêtes demandées par le code de l'app (Ktor + Coil), cache compris.
 * - networkRequests (Y) : réponses réellement reçues du réseau (OkHttp).
 * - bytesReceived (Z) : octets reçus sur le réseau (en-têtes + corps, avant décompression).
 */
data class NetworkCounts(
    val appRequests: Int = 0,
    val networkRequests: Int = 0,
    val bytesReceived: Long = 0,
) {
    val fromCache: Int get() = appRequests - networkRequests
}

class NetworkCounter {
    private val state = MutableStateFlow(NetworkCounts())
    val counts: StateFlow<NetworkCounts> = state.asStateFlow()

    fun onAppRequest() = state.update { it.copy(appRequests = it.appRequests + 1) }

    fun onNetworkResponse(headerBytes: Long) = state.update {
        it.copy(networkRequests = it.networkRequests + 1, bytesReceived = it.bytesReceived + headerBytes)
    }

    fun onBodyBytes(byteCount: Long) = state.update { it.copy(bytesReceived = it.bytesReceived + byteCount) }

    fun reset() = state.update { NetworkCounts() }
}

/** Plugin Ktor : compte chaque requête émise par l'app, avant tout cache. */
fun requestCounterPlugin(counter: NetworkCounter) = createClientPlugin("RequestCounter") {
    onRequest { _, _ -> counter.onAppRequest() }
}

/** EventListener OkHttp : ne voit que ce qui passe réellement sur le réseau. */
class CountingEventListener(private val counter: NetworkCounter) : EventListener() {
    override fun responseHeadersEnd(call: Call, response: Response) {
        val statusLine = "${response.protocol} ${response.code} ${response.message}\r\n".length
        counter.onNetworkResponse(statusLine + response.headers.byteCount() + 2)
    }

    override fun responseBodyEnd(call: Call, byteCount: Long) {
        counter.onBodyBytes(byteCount)
    }
}
