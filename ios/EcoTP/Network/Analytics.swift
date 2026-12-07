import Foundation

/// Étape 0 : chaque événement part immédiatement, en une requête.
struct Analytics: Sendable {
    let api: APIClient

    func screenView(_ screen: String) {
        let api = api
        Task {
            try? await api.sendAnalytics(AnalyticsEvent(event: "screen_view", screen: screen))
        }
    }
}
