import SwiftUI

struct TaskDetailView: View {
    let api: APIClient
    let taskId: Int
    @State private var task: TaskItem?
    @State private var errorMessage: String?

    var body: some View {
        VStack(spacing: 0) {
            CounterBanner()
            if let task {
                ScrollView {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(task.title).font(.title2).bold()
                        Text("\(statusLabel(task.status)) · \(task.author)").font(.subheadline)
                        Text(task.description).font(.body).padding(.top, 4)
                    }
                    .padding()
                    .frame(maxWidth: .infinity, alignment: .leading)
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
            do {
                task = try await api.task(id: taskId)
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }
}
