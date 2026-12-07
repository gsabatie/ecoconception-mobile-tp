import SwiftUI

struct TaskDetailView: View {
    let api: APIClient
    let analytics: Analytics
    let taskId: Int
    @State private var task: TaskItem?
    @State private var errorMessage: String?

    var body: some View {
        VStack(spacing: 0) {
            CounterBanner()
            if let task {
                ScrollView {
                    VStack(alignment: .leading, spacing: 12) {
                        Color.clear
                            .aspectRatio(1.5, contentMode: .fit)
                            .overlay(RemoteImage(api: api, url: api.imageURL(imageId: task.imageId)))
                            .clipped()
                        VStack(alignment: .leading, spacing: 8) {
                            Text(task.title).font(.title2).bold()
                            Text(statusLabel(task.status)).font(.subheadline)
                            Text(task.description).font(.body)
                        }
                        .padding(.horizontal)
                    }
                }
                .accessibilityIdentifier("task-detail")
            } else if let errorMessage {
                Text("Erreur : \(errorMessage)").padding()
                Spacer()
            } else {
                ProgressView().frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .navigationTitle(task?.title ?? "Détail")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            analytics.screenView("detail")
            do {
                task = try await api.task(id: taskId)
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }
}
