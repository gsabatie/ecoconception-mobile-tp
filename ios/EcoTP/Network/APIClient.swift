import Foundation

struct APIError: LocalizedError {
    let statusCode: Int
    var errorDescription: String? { "HTTP \(statusCode)" }
}

final class APIClient: Sendable {
    let baseURL: URL
    private let session: URLSession

    init(counter: NetworkCounter) {
        let value = Bundle.main.object(forInfoDictionaryKey: "API_BASE_URL") as? String ?? "http://localhost:3000"
        baseURL = URL(string: value)!

        let configuration = URLSessionConfiguration.default
        // Étape 3 : cache HTTP en mémoire et sur disque (100 Mo dans Caches), qui survit
        // au redémarrage de l'app. URLCache ne stocke pas une réponse plus grosse qu'environ
        // 5 % de sa capacité.
        let cacheDirectory = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("http_cache")
        configuration.urlCache = URLCache(
            memoryCapacity: 50 * 1024 * 1024,
            diskCapacity: 100 * 1024 * 1024,
            directory: cacheDirectory
        )
        configuration.requestCachePolicy = .useProtocolCachePolicy
        session = URLSession(configuration: configuration, delegate: MetricsDelegate(counter: counter), delegateQueue: nil)
    }

    /// Étape 5 : une seule route pour l'écran liste, nom de l'auteur inclus.
    /// Étape 7 : par pages de 20.
    func taskList(page: Int, size: Int = 20) async throws -> TaskPage {
        try await get(url("bff/task-list", query: [
            URLQueryItem(name: "page", value: String(page)),
            URLQueryItem(name: "size", value: String(size)),
        ]))
    }

    func task(id: Int) async throws -> TaskItem {
        try await get(url("tasks/\(id)"))
    }

    // Étape 8 : images à la taille d'affichage, en WebP (décodé nativement depuis iOS 14).
    // Vignette 64 pt = 128 px en @2x, 192 px en @3x : 160 px ; détail pleine largeur ≈ 1080 px.
    func thumbnailURL(imageId: Int) -> URL {
        url("images/\(imageId)", query: [URLQueryItem(name: "w", value: "160"), URLQueryItem(name: "format", value: "webp")])
    }

    func imageURL(imageId: Int) -> URL {
        url("images/\(imageId)", query: [URLQueryItem(name: "w", value: "1080"), URLQueryItem(name: "format", value: "webp")])
    }

    func data(from url: URL) async throws -> Data {
        let (data, response) = try await session.data(from: url)
        try check(response)
        return data
    }

    /// Étape 9 : les événements partent en un seul lot.
    func sendAnalyticsBatch(_ events: [AnalyticsEvent]) async throws {
        var request = URLRequest(url: url("analytics/batch"))
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(events)
        let (_, response) = try await session.data(for: request)
        try check(response)
    }

    func url(_ path: String, query: [URLQueryItem] = []) -> URL {
        var components = URLComponents(url: baseURL.appendingPathComponent(path), resolvingAgainstBaseURL: false)!
        if !query.isEmpty { components.queryItems = query }
        return components.url!
    }

    private func get<T: Decodable>(_ url: URL) async throws -> T {
        try JSONDecoder().decode(T.self, from: try await data(from: url))
    }

    private func check(_ response: URLResponse) throws {
        if let http = response as? HTTPURLResponse, !(200..<300).contains(http.statusCode) {
            throw APIError(statusCode: http.statusCode)
        }
    }
}
