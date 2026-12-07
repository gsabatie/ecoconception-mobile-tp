import SwiftUI

struct TaskListView: View {
    let api: APIClient
    let analytics: Analytics
    @State private var tasks: [TaskListItem]?
    @State private var errorMessage: String?

    var body: some View {
        VStack(spacing: 0) {
            CounterBanner()
            content
        }
        .navigationTitle("Tâches")
        .navigationBarTitleDisplayMode(.inline)
        // La liste est rechargée à chaque affichage de l'écran (revalidée par ETag depuis l'étape 4).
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
                NavigationLink(destination: TaskDetailView(api: api, analytics: analytics, taskId: task.id)) {
                    TaskRow(api: api, task: task)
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
        analytics.screenView("list")
        do {
            tasks = try await api.taskList()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

/// Étape 5 : le nom de l'auteur arrive avec la liste, plus d'appel /users par cellule.
private struct TaskRow: View {
    let api: APIClient
    let task: TaskListItem

    var body: some View {
        HStack(spacing: 12) {
            RemoteImage(api: api, url: api.thumbnailURL(imageId: task.imageId))
                .frame(width: 64, height: 64)
                .clipShape(RoundedRectangle(cornerRadius: 8))
            VStack(alignment: .leading, spacing: 4) {
                Text(task.title).font(.headline).lineLimit(2)
                Text("\(statusLabel(task.status)) · \(task.authorName)")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .padding(.vertical, 4)
    }
}
