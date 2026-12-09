import Foundation

struct TaskItem: Codable, Identifiable, Sendable {
    let id: Int
    let title: String
    let status: String
    let author: String
    let description: String
    let createdAt: String
}

func statusLabel(_ status: String) -> String {
    switch status {
    case "TO_DO": "À faire"
    case "DOING": "En cours"
    case "DONE": "Terminée"
    default: status
    }
}
