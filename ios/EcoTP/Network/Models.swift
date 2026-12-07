import Foundation

struct TaskItem: Codable, Identifiable, Sendable {
    let id: Int
    let title: String
    let status: String
    let authorId: Int
    let description: String
    let imageId: Int
    let createdAt: String
}

/// Étape 5 : élément de liste renvoyé par le BFF, avec le nom de l'auteur.
struct TaskListItem: Codable, Identifiable, Sendable {
    let id: Int
    let title: String
    let status: String
    let authorId: Int
    let authorName: String
    let description: String
    let imageId: Int
    let createdAt: String
}

struct AnalyticsEvent: Codable, Sendable {
    let event: String
    let screen: String
}

func statusLabel(_ status: String) -> String {
    switch status {
    case "TO_DO": "À faire"
    case "DOING": "En cours"
    case "DONE": "Terminée"
    default: status
    }
}
