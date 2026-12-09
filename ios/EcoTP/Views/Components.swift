import SwiftUI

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
