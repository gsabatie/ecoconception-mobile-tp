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

struct User: Codable, Sendable {
    let id: Int
    let name: String
    let avatarColor: String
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
