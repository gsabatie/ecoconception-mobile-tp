package fr.octo.ecotp.data

import kotlinx.serialization.Serializable

@Serializable
data class Task(
    val id: Int,
    val title: String,
    val status: String,
    val author: String,
    val description: String,
    val createdAt: String,
)

fun statusLabel(status: String): String = when (status) {
    "TO_DO" -> "À faire"
    "DOING" -> "En cours"
    "DONE" -> "Terminée"
    else -> status
}
