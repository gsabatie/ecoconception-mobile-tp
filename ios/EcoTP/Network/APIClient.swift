import Foundation

struct APIError: LocalizedError {
    let statusCode: Int
    var errorDescription: String? { "HTTP \(statusCode)" }
}

/// Un seul appel par écran : la liste des tâches, puis le détail d'une tâche.
final class APIClient: Sendable {
    let baseURL: URL
    private let session: URLSession

    init(counter: NetworkCounter) {
        let value = Bundle.main.object(forInfoDictionaryKey: "API_BASE_URL") as? String ?? "http://localhost:3000"
        baseURL = URL(string: value)!

        let configuration = URLSessionConfiguration.default
        // Étape 3 : cache HTTP en mémoire et sur disque (Caches/http_cache), qui survit au redémarrage de
        // l'app. Quand une réponse a expiré, URLSession envoie If-None-Match et réutilise sa copie sur 304.
        let cacheDirectory = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("http_cache")
        configuration.urlCache = URLCache(
            memoryCapacity: 20 * 1024 * 1024,
            diskCapacity: 100 * 1024 * 1024,
            directory: cacheDirectory
        )
        configuration.requestCachePolicy = .useProtocolCachePolicy
        session = URLSession(configuration: configuration, delegate: MetricsDelegate(counter: counter), delegateQueue: nil)
    }

    func tasks() async throws -> [TaskItem] {
        try await get(baseURL.appendingPathComponent("tasks"))
    }

    func task(id: Int) async throws -> TaskItem {
        try await get(baseURL.appendingPathComponent("tasks/\(id)"))
    }

    private func get<T: Decodable>(_ url: URL) async throws -> T {
        let (data, response) = try await session.data(from: url)
        if let http = response as? HTTPURLResponse, !(200..<300).contains(http.statusCode) {
            throw APIError(statusCode: http.statusCode)
        }
        return try JSONDecoder().decode(T.self, from: data)
    }
}
