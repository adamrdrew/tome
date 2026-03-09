import SwiftUI

struct WoodBackground: View {
    var body: some View {
        ZStack {
            // Base color
            Color(red: 0.28, green: 0.18, blue: 0.10)

            // Warm overlay
            LinearGradient(
                colors: [
                    Color(red: 0.35, green: 0.22, blue: 0.12).opacity(0.8),
                    Color(red: 0.25, green: 0.15, blue: 0.08).opacity(0.9),
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            // Subtle horizontal wood-grain shading
            LinearGradient(
                stops: [
                    .init(color: .white.opacity(0.0), location: 0.0),
                    .init(color: .white.opacity(0.02), location: 0.15),
                    .init(color: .black.opacity(0.02), location: 0.3),
                    .init(color: .white.opacity(0.01), location: 0.5),
                    .init(color: .black.opacity(0.03), location: 0.7),
                    .init(color: .white.opacity(0.01), location: 0.85),
                    .init(color: .black.opacity(0.01), location: 1.0),
                ],
                startPoint: .top,
                endPoint: .bottom
            )

            // Vignette
            RadialGradient(
                colors: [.clear, .black.opacity(0.3)],
                center: .center,
                startRadius: 200,
                endRadius: 800
            )
        }
        .ignoresSafeArea()
    }
}
