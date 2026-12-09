package fr.octo.ecotp.data

import fr.octo.ecotp.BuildConfig
import io.ktor.client.HttpClient
import io.ktor.client.call.body
import io.ktor.client.request.get

/** Un seul appel par écran : la liste des tâches, puis le détail d'une tâche. */
class Api(private val client: HttpClient, private val baseUrl: String = BuildConfig.API_BASE_URL) {

    suspend fun tasks(): List<Task> = client.get("$baseUrl/tasks").body()

    suspend fun task(id: Int): Task = client.get("$baseUrl/tasks/$id").body()
}
