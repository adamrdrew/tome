import SwiftUI

struct ArticleTabBar: View {
    let articles: [OpenArticle]
    let activeID: UUID
    let onSelect: (UUID) -> Void
    let onClose: (UUID) -> Void

    var body: some View {
        VStack(spacing: 1) {
            ForEach(articles) { article in
                let isActive = article.id == activeID
                let colors = article.article.coverGradientColors
                let tabWidth: CGFloat = isActive ? 40 : 28

                Button {
                    onSelect(article.id)
                } label: {
                    ZStack {
                        UnevenRoundedRectangle(
                            topLeadingRadius: 6,
                            bottomLeadingRadius: 6,
                            bottomTrailingRadius: 0,
                            topTrailingRadius: 0
                        )
                        .fill(
                            LinearGradient(
                                colors: [Color(hex: colors.primary), Color(hex: colors.secondary)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .shadow(color: .black.opacity(isActive ? 0.35 : 0.15), radius: 3, x: -2, y: 0)

                        // Rotated title, clipped to tab bounds
                        Text(article.article.displayTitle)
                            .font(.system(size: 9, weight: .semibold, design: .serif))
                            .foregroundStyle(.white.opacity(isActive ? 0.95 : 0.7))
                            .lineLimit(1)
                            .fixedSize()
                            .rotationEffect(.degrees(-90))

                        // Close button pinned to top of active tab
                        if isActive {
                            VStack {
                                Button {
                                    onClose(article.id)
                                } label: {
                                    Image(systemName: "xmark")
                                        .font(.system(size: 7, weight: .heavy))
                                        .foregroundStyle(.white.opacity(0.8))
                                        .frame(width: 14, height: 14)
                                        .background(.black.opacity(0.35), in: Circle())
                                }
                                .padding(.top, 4)
                                Spacer()
                            }
                        }
                    }
                    .frame(width: tabWidth, height: 80)
                    .clipped()
                }
                .buttonStyle(.plain)
            }
        }
    }
}
