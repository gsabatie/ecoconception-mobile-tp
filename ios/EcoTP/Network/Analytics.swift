import BackgroundTasks
import Foundation

/// Étape 9 : file d'attente des événements, dans un fichier local (Application Support).
actor AnalyticsStore {
    private let fileURL: URL

    init() {
        let directory = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        fileURL = directory.appendingPathComponent("analytics-events.json")
    }

    func append(_ event: AnalyticsEvent) {
        save(load() + [event])
    }

    /// Événements en attente d'envoi, dans l'ordre.
    func pending() -> [AnalyticsEvent] {
        load()
    }

    /// Retire les `count` premiers événements, envoyés avec succès.
    func acknowledge(_ count: Int) {
        let rest = Array(load().dropFirst(count))
        if rest.isEmpty {
            try? FileManager.default.removeItem(at: fileURL)
        } else {
            save(rest)
        }
    }

    private func load() -> [AnalyticsEvent] {
        guard let data = try? Data(contentsOf: fileURL) else { return [] }
        return (try? JSONDecoder().decode([AnalyticsEvent].self, from: data)) ?? []
    }

    private func save(_ events: [AnalyticsEvent]) {
        try? JSONEncoder().encode(events).write(to: fileURL, options: .atomic)
    }
}

/// Étape 9 : les événements ne partent plus un par un. Ils sont stockés, puis envoyés en un seul
/// lot par une `BGProcessingTask`, quand l'iPhone est branché et connecté.
struct Analytics: Sendable {
    static let taskIdentifier = "fr.octo.ecotp.analytics"

    let api: APIClient
    let store = AnalyticsStore()

    func screenView(_ screen: String) {
        let store = store
        Task {
            await store.append(AnalyticsEvent(event: "screen_view", screen: screen))
            await Self.scheduleIfNeeded()
        }
    }

    /// À appeler avant la fin du lancement de l'app (EcoTPApp.init).
    func registerBackgroundTask() {
        let analytics = self
        BGTaskScheduler.shared.register(forTaskWithIdentifier: Self.taskIdentifier, using: nil) { task in
            nonisolated(unsafe) let task = task
            let work = Task { await analytics.flush() }
            task.expirationHandler = { work.cancel() }
            Task { task.setTaskCompleted(success: await work.value) }
        }
    }

    func flush() async -> Bool {
        let events = await store.pending()
        guard !events.isEmpty else { return true }
        do {
            try await api.sendAnalyticsBatch(events)
            await store.acknowledge(events.count)
            return true
        } catch {
            return false
        }
    }

    /// Un seul envoi programmé à la fois : il emportera tous les événements en attente.
    private static func scheduleIfNeeded() async {
        let pending = await BGTaskScheduler.shared.pendingTaskRequests()
        guard !pending.contains(where: { $0.identifier == taskIdentifier }) else { return }
        let request = BGProcessingTaskRequest(identifier: taskIdentifier)
        request.requiresNetworkConnectivity = true
        request.requiresExternalPower = true
        request.earliestBeginDate = Date(timeIntervalSinceNow: 15 * 60)
        // Échoue sur le simulateur (pas de tâches d'arrière-plan) : l'événement reste en file.
        try? BGTaskScheduler.shared.submit(request)
    }
}
