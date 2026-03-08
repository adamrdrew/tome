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

            // Subtle grain texture (simulated with overlapping gradients)
            VStack(spacing: 0) {
                ForEach(0..<20, id: \.self) { i in
                    Rectangle()
                        .fill(
                            LinearGradient(
                                colors: [
                                    .white.opacity(Double.random(in: 0.01...0.03)),
                                    .clear,
                                    .black.opacity(Double.random(in: 0.01...0.04)),
                                ],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(height: CGFloat.random(in: 30...80))
                        .offset(x: CGFloat(i % 3) * 10 - 10)
                }
            }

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
