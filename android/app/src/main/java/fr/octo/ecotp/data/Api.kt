package fr.octo.ecotp.data

import fr.octo.ecotp.BuildConfig
import io.ktor.client.HttpClient
import io.ktor.client.call.body
import io.ktor.client.request.get
import io.ktor.client.request.parameter
import io.ktor.client.request.post
import io.ktor.client.request.setBody
import io.ktor.http.ContentType
import io.ktor.http.contentType

class Api(private val client: HttpClient, private val baseUrl: String = BuildConfig.API_BASE_URL) {

    // Étape 5 : une seule route pour l'écran liste, nom de l'auteur inclus.
    // Étape 7 : par pages de 20.
    suspend fun taskList(page: Int, size: Int = 20): TaskPage = client.get("$baseUrl/bff/task-list") {
        parameter("page", page)
        parameter("size", size)
    }.body()

    suspend fun task(id: Int): Task = client.get("$baseUrl/tasks/$id").body()

    suspend fun sendAnalytics(event: AnalyticsEvent) {
        client.post("$baseUrl/analytics") {
            contentType(ContentType.Application.Json)
            setBody(event)
        }
    }

    fun thumbnailUrl(imageId: Int) = "$baseUrl/images/$imageId"

    fun imageUrl(imageId: Int) = "$baseUrl/images/$imageId"
}
