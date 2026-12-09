import SwiftUI

@main
struct EcoTPApp: App {
    @StateObject private var counter: NetworkCounter
    private let api: APIClient

    init() {
        let counter = NetworkCounter()
        _counter = StateObject(wrappedValue: counter)
        api = APIClient(counter: counter)
    }

    var body: some Scene {
        WindowGroup {
            NavigationView {
                TaskListView(api: api)
            }
            .navigationViewStyle(.stack)
            .environmentObject(counter)
        }
    }
}
