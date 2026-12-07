import Foundation

/// Compteur affiché dans le bandeau de l'app.
/// - appRequests (X) : requêtes demandées par l'app, cache compris (tâches URLSession terminées).
/// - networkRequests (Y) : requêtes servies par le réseau (`resourceFetchType == .networkLoad`).
/// - bytesReceived (Z) : octets reçus sur le réseau (en-têtes + corps, avant décompression).
@MainActor
final class NetworkCounter: ObservableObject {
    @Published private(set) var appRequests = 0
    @Published private(set) var networkRequests = 0
    @Published private(set) var bytesReceived: Int64 = 0

    var fromCache: Int { appRequests - networkRequests }

    func record(networkLoad: Bool, bytes: Int64) {
        appRequests += 1
        if networkLoad { networkRequests += 1 }
        bytesReceived += bytes
    }

    func reset() {
        appRequests = 0
        networkRequests = 0
        bytesReceived = 0
    }
}

/// Délégué URLSession : lit les métriques de chaque tâche terminée.
final class MetricsDelegate: NSObject, URLSessionTaskDelegate, Sendable {
    private let counter: NetworkCounter

    init(counter: NetworkCounter) {
        self.counter = counter
    }

    func urlSession(_ session: URLSession, task: URLSessionTask, didFinishCollecting metrics: URLSessionTaskMetrics) {
        let network = metrics.transactionMetrics.filter { $0.resourceFetchType == .networkLoad }
        let bytes = network.reduce(Int64(0)) {
            $0 + $1.countOfResponseHeaderBytesReceived + $1.countOfResponseBodyBytesReceived
        }
        let networkLoad = !network.isEmpty
        let counter = counter
        Task { @MainActor in counter.record(networkLoad: networkLoad, bytes: bytes) }
    }
}
