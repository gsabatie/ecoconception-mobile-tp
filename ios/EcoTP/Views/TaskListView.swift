import SwiftUI

struct TaskListView: View {
    let api: APIClient
    @State private var tasks: [TaskItem]?
    @State private var errorMessage: String?

    var body: some View {
        VStack(spacing: 0) {
            CounterBanner()
            content
        }
        .navigationTitle("Tâches")
        .navigationBarTitleDisplayMode(.inline)
        // La liste est rechargée à chaque affichage de l'écran, y compris au retour du détail.
        .onAppear {
            Task { await load() }
        }
    }

    @ViewBuilder
    private var content: some View {
        if let errorMessage {
            Text("Erreur : \(errorMessage)").padding()
            Spacer()
        } else if let tasks {
            List(tasks) { task in
                NavigationLink(destination: TaskDetailView(api: api, taskId: task.id)) {
                    TaskRow(task: task)
                }
                .accessibilityIdentifier("task-cell-\(task.id)")
            }
            .listStyle(.plain)
            .accessibilityIdentifier("task-list")
        } else {
            ProgressView().frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private func load() async {
        do {
            tasks = try await api.tasks()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

private struct TaskRow: View {
    let task: TaskItem

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(task.title).font(.headline).lineLimit(2)
            Text("\(statusLabel(task.status)) · \(task.author)")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding(.vertical, 6)
    }
}
