import SwiftUI
import UIKit

struct BookCoverView: View {
    let article: Article
    let width: CGFloat
    let height: CGFloat
    var showTitle: Bool = true
    var onTap: ((CGRect) -> Void)? = nil

    @Environment(\.hiddenBookId) private var hiddenBookId
    @State private var isPressed = false
    @State private var imageLoaded = false
    @State private var coverFrame: CGRect = .zero

    private var coverGradient: LinearGradient {
        let colors = article.coverGradientColors
        return LinearGradient(
            colors: [
                Color(hex: colors.primary),
                Color(hex: colors.secondary),
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    var body: some View {
        Button {
            onTap?(coverFrame)
        } label: {
            VStack(spacing: 5) {
                // Title label above cover
                if showTitle {
                    Text(article.displayTitle)
                        .font(.system(size: 11, weight: .medium, design: .serif))
                        .foregroundStyle(.white.opacity(0.85))
                        .lineLimit(2)
                        .truncationMode(.tail)
                        .multilineTextAlignment(.center)
                        .frame(width: width, height: 30, alignment: .top)
                }

                // Book cover
                ZStack {
                    // Book body with gradient
                    RoundedRectangle(cornerRadius: 4)
                        .fill(coverGradient)

                    // Cover image
                    if let data = article.cachedThumbnailData, let uiImage = UIImage(data: data) {
                        Image(uiImage: uiImage)
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                            .frame(width: width, height: height)
                            .clipped()
                            .clipShape(RoundedRectangle(cornerRadius: 4))
                            .allowsHitTesting(false)
                    } else if let url = article.thumbnailURL {
                        AsyncImage(url: url) { phase in
                            switch phase {
                            case .success(let image):
                                image
                                    .resizable()
                                    .aspectRatio(contentMode: .fill)
                                    .frame(width: width, height: height)
                                    .clipped()
                                    .clipShape(RoundedRectangle(cornerRadius: 4))
                                    .transition(.opacity.combined(with: .scale(scale: 0.95)))
                                    .onAppear { imageLoaded = true }
                            case .failure:
                                coverOverlay
                            default:
                                EmptyView()
                            }
                        }
                        .allowsHitTesting(false)
                    } else {
                        coverOverlay
                    }

                    // Spine highlight (left edge)
                    HStack(spacing: 0) {
                        LinearGradient(
                            colors: [
                                .white.opacity(0.25),
                                .white.opacity(0.05),
                                .clear,
                            ],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                        .frame(width: 8)

                        Spacer()
                    }
                    .allowsHitTesting(false)

                    // Top/bottom edge darkening
                    VStack(spacing: 0) {
                        LinearGradient(
                            colors: [.black.opacity(0.15), .clear],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                        .frame(height: 6)

                        Spacer()

                        LinearGradient(
                            colors: [.clear, .black.opacity(0.2)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                        .frame(height: 12)
                    }
                    .allowsHitTesting(false)
                }
                .frame(width: width, height: height)
                .clipShape(RoundedRectangle(cornerRadius: 4))
                .shadow(color: .black.opacity(0.4), radius: 4, x: 2, y: 4)
                .shadow(color: .black.opacity(0.2), radius: 1, x: 1, y: 1)
                .onGeometryChange(for: CGRect.self) { proxy in
                    proxy.frame(in: .named("content"))
                } action: { newFrame in
                    coverFrame = newFrame
                }

            }
            // Explicit hit area for the entire button, unaffected by 3D transform
            .contentShape(Rectangle())
        }
        .buttonStyle(BookButtonStyle())
        .opacity(hiddenBookId == article.id ? 0 : 1)
        .animation(.easeInOut(duration: 0.2), value: isPressed)
        .animation(.easeIn(duration: 0.4), value: imageLoaded)
    }

    private var coverOverlay: some View {
        VStack(spacing: 8) {
            Spacer()

            // Decorative line
            Rectangle()
                .fill(.white.opacity(0.3))
                .frame(width: width * 0.6, height: 1)

            Text(article.displayTitle)
                .font(.system(size: min(14, width * 0.12), weight: .semibold, design: .serif))
                .foregroundStyle(.white.opacity(0.9))
                .multilineTextAlignment(.center)
                .lineLimit(4)
                .padding(.horizontal, 8)

            Rectangle()
                .fill(.white.opacity(0.3))
                .frame(width: width * 0.4, height: 1)

            Spacer()
            Spacer()
        }
        .frame(width: width, height: height)
    }
}

// MARK: - Book Button Style

struct BookButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.95 : 1.0)
            .brightness(configuration.isPressed ? -0.05 : 0)
            .animation(.spring(response: 0.3, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

// MARK: - Hidden Book Environment Key

private struct HiddenBookIdKey: EnvironmentKey {
    nonisolated static let defaultValue: Int? = nil
}

extension EnvironmentValues {
    var hiddenBookId: Int? {
        get { self[HiddenBookIdKey.self] }
        set { self[HiddenBookIdKey.self] = newValue }
    }
}

// MARK: - Color Hex Extension

extension Color {
    init(hex: UInt, opacity: Double = 1.0) {
        self.init(
            red: Double((hex >> 16) & 0xFF) / 255.0,
            green: Double((hex >> 8) & 0xFF) / 255.0,
            blue: Double(hex & 0xFF) / 255.0,
            opacity: opacity
        )
    }
}
