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

    // Étape 9 : les événements partent en un seul lot.
    suspend fun sendAnalyticsBatch(events: List<AnalyticsEvent>) {
        client.post("$baseUrl/analytics/batch") {
            contentType(ContentType.Application.Json)
            setBody(events)
        }
    }

    // Étape 8 : images à la taille d'affichage, en WebP.
    // Vignette 64 dp ≈ 160 px à densité 2,5 ; détail pleine largeur ≈ 1080 px.
    fun thumbnailUrl(imageId: Int) = "$baseUrl/images/$imageId?w=160&format=webp"

    fun imageUrl(imageId: Int) = "$baseUrl/images/$imageId?w=1080&format=webp"
}
