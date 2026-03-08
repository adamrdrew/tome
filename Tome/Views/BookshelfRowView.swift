import SwiftUI

struct BookshelfRowView: View {
    let articles: [Article]
    let bookWidth: CGFloat
    let bookHeight: CGFloat
    let onBookTapped: (Article) -> Void

    var body: some View {
        ZStack(alignment: .bottom) {
            // Shelf graphic (no hit testing — books handle taps)
            shelfGraphic
                .allowsHitTesting(false)

            // Books on shelf
            HStack(alignment: .bottom, spacing: 14) {
                ForEach(articles) { article in
                    BookCoverView(
                        article: article,
                        width: bookWidth,
                        height: bookHeight,
                        onTap: { onBookTapped(article) }
                    )
                    .padding(.bottom, 28)
                }
            }
            .padding(.horizontal, 20)
        }
    }

    private var shelfGraphic: some View {
        VStack(spacing: 0) {
            Spacer()

            // Shelf surface
            ZStack {
                // Main shelf body
                Rectangle()
                    .fill(
                        LinearGradient(
                            colors: [
                                Color(red: 0.55, green: 0.36, blue: 0.22),
                                Color(red: 0.50, green: 0.32, blue: 0.18),
                                Color(red: 0.45, green: 0.28, blue: 0.15),
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .frame(height: 22)

                // Wood grain lines
                VStack(spacing: 3) {
                    ForEach(0..<3, id: \.self) { _ in
                        Rectangle()
                            .fill(.white.opacity(0.04))
                            .frame(height: 0.5)
                    }
                }
                .frame(height: 22)
            }

            // Shelf front lip
            Rectangle()
                .fill(
                    LinearGradient(
                        colors: [
                            Color(red: 0.60, green: 0.40, blue: 0.25),
                            Color(red: 0.52, green: 0.34, blue: 0.20),
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .frame(height: 8)
                .shadow(color: .black.opacity(0.35), radius: 6, y: 4)

            // Shelf bottom shadow
            LinearGradient(
                colors: [.black.opacity(0.15), .clear],
                startPoint: .top,
                endPoint: .bottom
            )
            .frame(height: 10)
        }
    }
}
