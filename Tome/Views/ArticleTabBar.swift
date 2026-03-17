import SwiftUI

struct ArticleTabBar: View {
    @Environment(ReadingSettings.self) private var settings

    let articles: [OpenArticle]
    let activeID: UUID
    let onSelect: (UUID) -> Void
    let onClose: (UUID) -> Void

    private let tabHeight: CGFloat = 50
    private let tabSpacing: CGFloat = 2
    private let stepSize: CGFloat = 12
    private let maxSteps: Int = 4

    private var activeIdx: Int {
        articles.firstIndex(where: { $0.id == activeID }) ?? 0
    }

    var body: some View {
        HStack(spacing: 0) {
            // Book spine — thin dark edge
            LinearGradient(
                colors: [.black.opacity(0.2), .black.opacity(0.05)],
                startPoint: .leading,
                endPoint: .trailing
            )
            .frame(width: 3)

            // Tab list
            VStack(alignment: .leading, spacing: tabSpacing) {
                Spacer(minLength: 0)

                ForEach(Array(articles.enumerated()), id: \.element.id) { index, article in
                    let isActive = article.id == activeID
                    let distance = min(abs(index - activeIdx), maxSteps)

                    articleTab(
                        article: article,
                        isActive: isActive,
                        stepDistance: distance
                    )
                }

                Spacer(minLength: 0)
            }
            .padding(.leading, 2)
        }
        .background(settings.theme.backgroundColor)
    }

    @ViewBuilder
    private func articleTab(
        article: OpenArticle,
        isActive: Bool,
        stepDistance: Int
    ) -> some View {
        let colors = article.article.coverGradientColors
        let indent = CGFloat(stepDistance) * stepSize

        Button {
            onSelect(article.id)
        } label: {
            HStack(spacing: 6) {
                Text(article.article.displayTitle)
                    .font(.system(
                        size: isActive ? 14 : 13,
                        weight: isActive ? .bold : .medium,
                        design: .serif
                    ))
                    .foregroundStyle(.white.opacity(isActive ? 1.0 : 0.8))
                    .lineLimit(1)

                Spacer(minLength: 0)

                if isActive {
                    Button {
                        onClose(article.id)
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 16))
                            .symbolRenderingMode(.hierarchical)
                            .foregroundStyle(.white.opacity(0.5))
                    }
                }
            }
            .padding(.leading, 12)
            .padding(.trailing, 8)
            .frame(height: tabHeight)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                UnevenRoundedRectangle(
                    topLeadingRadius: 0,
                    bottomLeadingRadius: 0,
                    bottomTrailingRadius: 8,
                    topTrailingRadius: 8
                )
                .fill(
                    LinearGradient(
                        colors: [
                            Color(hex: colors.primary),
                            Color(hex: colors.secondary)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .shadow(
                    color: .black.opacity(isActive ? 0.3 : 0.12),
                    radius: isActive ? 4 : 2,
                    y: 1
                )
            )
            .padding(.trailing, indent)
        }
        .buttonStyle(.plain)
    }
}
