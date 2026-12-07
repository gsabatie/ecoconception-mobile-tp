package fr.octo.ecotp.data

import kotlinx.serialization.Serializable

@Serializable
data class Task(
    val id: Int,
    val title: String,
    val status: String,
    val authorId: Int,
    val description: String,
    val imageId: Int,
    val createdAt: String,
)

@Serializable
data class User(
    val id: Int,
    val name: String,
    val avatarColor: String,
)

@Serializable
data class AnalyticsEvent(
    val event: String,
    val screen: String,
)

fun statusLabel(status: String): String = when (status) {
    "TO_DO" -> "À faire"
    "DOING" -> "En cours"
    "DONE" -> "Terminée"
    else -> status
}
