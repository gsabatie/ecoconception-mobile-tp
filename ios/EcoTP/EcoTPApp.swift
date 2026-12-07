import SwiftUI

@main
struct EcoTPApp: App {
    @StateObject private var counter: NetworkCounter
    private let api: APIClient
    private let analytics: Analytics

    init() {
        let counter = NetworkCounter()
        _counter = StateObject(wrappedValue: counter)
        api = APIClient(counter: counter)
        analytics = Analytics(api: api)
    }

    var body: some Scene {
        WindowGroup {
            NavigationView {
                TaskListView(api: api, analytics: analytics)
            }
            .navigationViewStyle(.stack)
            .environmentObject(counter)
        }
    }
}
