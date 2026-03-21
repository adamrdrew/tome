import SwiftUI

struct ArticleTabBar: View {
    @Environment(ReadingSettings.self) private var settings

    let articles: [OpenArticle]
    let activeID: UUID
    let onSelect: (UUID) -> Void
    let onClose: (UUID) -> Void

    private let tabHeight: CGFloat = 46
    private let tabSpacing: CGFloat = 6
    private let spineWidth: CGFloat = 4
    private let pageEdgeWidth: CGFloat = 24

    var body: some View {
        HStack(spacing: 0) {
            // Book spine
            ZStack {
                LinearGradient(
                    colors: [.black.opacity(0.45), .black.opacity(0.15)],
                    startPoint: .leading,
                    endPoint: .trailing
                )
                Rectangle()
                    .fill(.white.opacity(0.08))
                    .frame(width: 1)
                    .frame(maxWidth: .infinity, alignment: .trailing)
            }
            .frame(width: spineWidth)

            // Page edges — vertical lines running full height,
            // representing book pages viewed from the side
            pageEdgeStrip
                .frame(width: pageEdgeWidth)
                .shadow(color: .black.opacity(0.12), radius: 3, x: 2)

            // Tabs — horizontal bookmarks emerging from the pages
            VStack(spacing: tabSpacing) {
                Spacer(minLength: 0)

                ForEach(articles) { article in
                    articleTab(
                        article: article,
                        isActive: article.id == activeID
                    )
                }

                Spacer(minLength: 0)
            }
        }
        .background(settings.theme.backgroundColor)
    }

    // MARK: - Page Edge Strip

    /// Draws densely packed vertical lines representing the edges of
    /// book pages, as seen looking at a book from above/the side.
    private var pageEdgeStrip: some View {
        Canvas { context, size in
            let lineSpacing: CGFloat = 1.8
            var x: CGFloat = 0
            var toggle = false

            while x < size.width {
                let brightness: CGFloat = toggle ? 0.72 : 0.83
                let rect = CGRect(x: x, y: 0, width: 1.0, height: size.height)
                context.fill(Path(rect), with: .color(Color(white: brightness)))
                x += lineSpacing
                toggle.toggle()
            }
        }
    }

    // MARK: - Tab

    @ViewBuilder
    private func articleTab(article: OpenArticle, isActive: Bool) -> some View {
        let tabColor = Self.tabColor(for: article.article.displayTitle)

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
                    .foregroundStyle(.white.opacity(isActive ? 1.0 : 0.85))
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
            .background(
                ZStack {
                    // Base gradient
                    UnevenRoundedRectangle(
                        topLeadingRadius: 0,
                        bottomLeadingRadius: 0,
                        bottomTrailingRadius: 8,
                        topTrailingRadius: 8
                    )
                    .fill(
                        LinearGradient(
                            colors: [
                                tabColor,
                                tabColor.mix(with: .black, by: 0.18)
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )

                    // Glossy aqua highlight
                    VStack(spacing: 0) {
                        UnevenRoundedRectangle(
                            topLeadingRadius: 0,
                            bottomLeadingRadius: 0,
                            bottomTrailingRadius: 0,
                            topTrailingRadius: 8
                        )
                        .fill(
                            LinearGradient(
                                colors: [
                                    .white.opacity(0.3),
                                    .white.opacity(0.04)
                                ],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        .frame(height: tabHeight * 0.45)
                        Spacer(minLength: 0)
                    }

                    // Bottom inner shadow
                    VStack {
                        Spacer(minLength: 0)
                        Rectangle()
                            .fill(.black.opacity(0.1))
                            .frame(height: 1)
                    }
                }
                .shadow(
                    color: .black.opacity(isActive ? 0.35 : 0.15),
                    radius: isActive ? 4 : 2,
                    y: 2
                )
            )
        }
        .buttonStyle(.plain)
    }

    // MARK: - Color Generation

    static func tabColor(for title: String) -> Color {
        var hash: UInt64 = 5381
        for char in title.unicodeScalars {
            hash = ((hash &<< 5) &+ hash) &+ UInt64(char.value)
        }
        let hue = Double(hash % 360) / 360.0
        let saturation = 0.45 + Double((hash >> 8) % 25) / 100.0
        let brightness = 0.40 + Double((hash >> 16) % 20) / 100.0
        return Color(hue: hue, saturation: saturation, brightness: brightness)
    }
}
