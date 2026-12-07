import SwiftUI
import UIKit

/// Image chargée par la session de l'app (et donc comptée), contrairement à AsyncImage
/// qui passe par URLSession.shared.
struct RemoteImage: View {
    let api: APIClient
    let url: URL
    @State private var image: UIImage?

    var body: some View {
        ZStack {
            Color(.systemGray5)
            if let image {
                Image(uiImage: image).resizable().scaledToFill()
            }
        }
        .task(id: url) {
            if let data = try? await api.data(from: url) {
                image = UIImage(data: data)
            }
        }
    }
}

struct CounterBanner: View {
    @EnvironmentObject private var counter: NetworkCounter

    var body: some View {
        HStack {
            Text("Requêtes app : \(counter.appRequests) · Réseau : \(counter.networkRequests) · Reçu : \(counter.bytesReceived / 1024) Ko · Cache : \(counter.fromCache)")
                .font(.caption)
                .accessibilityIdentifier("counter-bytes")
            Spacer()
            Button("Remettre à zéro") { counter.reset() }
                .font(.caption)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(Color.green.opacity(0.12))
    }
}
