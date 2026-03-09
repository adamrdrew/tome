import SwiftUI

struct BookshelfRowView: View {
    let articles: [Article]
    let bookWidth: CGFloat
    let bookHeight: CGFloat
    let onBookTapped: (Article, CGRect) -> Void

    // The shelf plank sits at the bottom; books rest on top of it
    private let shelfSurfaceHeight: CGFloat = 22
    private let shelfLipHeight: CGFloat = 8
    private let shelfShadowHeight: CGFloat = 10
    private var shelfTotalHeight: CGFloat { shelfSurfaceHeight + shelfLipHeight + shelfShadowHeight }

    var body: some View {
        ZStack(alignment: .bottom) {
            // Shelf graphic (no hit testing — books handle taps)
            shelfGraphic
                .allowsHitTesting(false)

            // Books sitting on the shelf surface
            // The bottom of each book cover should align with the top of the shelf plank
            HStack(alignment: .bottom, spacing: 14) {
                ForEach(articles) { article in
                    BookCoverView(
                        article: article,
                        width: bookWidth,
                        height: bookHeight,
                        onTap: { frame in onBookTapped(article, frame) }
                    )
                }
            }
            .padding(.horizontal, 20)
            // Push books up so their bottom edge rests on the shelf surface top
            .padding(.bottom, shelfLipHeight + shelfShadowHeight)
        }
    }

    private var shelfGraphic: some View {
        VStack(spacing: 0) {
            Spacer(minLength: 0)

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
                    .frame(height: shelfSurfaceHeight)

                // Wood grain lines
                VStack(spacing: 3) {
                    ForEach(0..<3, id: \.self) { _ in
                        Rectangle()
                            .fill(.white.opacity(0.04))
                            .frame(height: 0.5)
                    }
                }
                .frame(height: shelfSurfaceHeight)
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
                .frame(height: shelfLipHeight)
                .shadow(color: .black.opacity(0.35), radius: 6, y: 4)

            // Shelf bottom shadow
            LinearGradient(
                colors: [.black.opacity(0.15), .clear],
                startPoint: .top,
                endPoint: .bottom
            )
            .frame(height: shelfShadowHeight)
        }
    }
}
