package fr.octo.ecotp.data

import fr.octo.ecotp.BuildConfig
import io.ktor.client.HttpClient
import io.ktor.client.call.body
import io.ktor.client.request.get
import io.ktor.client.request.post
import io.ktor.client.request.setBody
import io.ktor.http.ContentType
import io.ktor.http.contentType

class Api(private val client: HttpClient, private val baseUrl: String = BuildConfig.API_BASE_URL) {

    suspend fun tasks(): List<Task> = client.get("$baseUrl/tasks").body()

    suspend fun task(id: Int): Task = client.get("$baseUrl/tasks/$id").body()

    suspend fun user(id: Int): User = client.get("$baseUrl/users/$id").body()

    suspend fun sendAnalytics(event: AnalyticsEvent) {
        client.post("$baseUrl/analytics") {
            contentType(ContentType.Application.Json)
            setBody(event)
        }
    }

    fun thumbnailUrl(imageId: Int) = "$baseUrl/images/$imageId"

    fun imageUrl(imageId: Int) = "$baseUrl/images/$imageId"
}
