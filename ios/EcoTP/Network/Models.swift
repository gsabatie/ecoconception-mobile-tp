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

/// Étape 5 : élément de liste renvoyé par le BFF. Étape 6 : seulement les champs affichés.
struct TaskListItem: Codable, Identifiable, Sendable {
    let id: Int
    let title: String
    let status: String
    let authorName: String
    let imageId: Int
}

/// Étape 7 : une page de la liste ; nextPage vaut nil sur la dernière.
struct TaskPage: Codable, Sendable {
    let items: [TaskListItem]
    let nextPage: Int?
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
