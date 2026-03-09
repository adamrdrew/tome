import SwiftUI
import SwiftData

struct BookFlipOverlay: View {
    @Binding var article: Article?
    @Binding var sourceFrame: CGRect

    @State private var displayedArticle: Article?
    @State private var isFlipped = false
    @State private var showBack = false
    @State private var isLoadingContent = false
    @State private var showReader = false
    @State private var readerContent: String?
    @State private var isSaved = false
    @State private var originFrame: CGRect = .zero

    @Environment(\.modelContext) private var modelContext

    var body: some View {
        ZStack {
            if displayedArticle != nil {
                Color.black
                    .opacity(isFlipped ? 0.7 : 0)
                    .ignoresSafeArea()
                    .onTapGesture { dismissFlip() }
            }

            if let displayed = displayedArticle {
                GeometryReader { geo in
                    let cardWidth = min(geo.size.width * 0.80, 580.0)
                    let cardHeight = min(geo.size.height * 0.82, 780.0)
                    let centerX = geo.size.width / 2
                    let centerY = geo.size.height / 2
                    let sourceX = originFrame.midX
                    let sourceY = originFrame.midY

                    let bookW = max(1, originFrame.width)
                    let bookH = max(1, originFrame.height)

                    ZStack {
                        if !showBack {
                            coverFront(article: displayed)
                        } else {
                            previewBack(article: displayed)
                                .rotation3DEffect(.degrees(180), axis: (x: 0, y: 1, z: 0))
                        }
                    }
                    .frame(
                        width: isFlipped ? cardWidth : bookW,
                        height: isFlipped ? cardHeight : bookH
                    )
                    .clipShape(RoundedRectangle(cornerRadius: isFlipped ? 14 : 4))
                    .shadow(
                        color: .black.opacity(isFlipped ? 0.5 : 0.2),
                        radius: isFlipped ? 30 : 4,
                        y: isFlipped ? 10 : 2
                    )
                    .rotation3DEffect(
                        .degrees(isFlipped ? 180 : 0),
                        axis: (x: 0, y: 1, z: 0),
                        perspective: 0.5
                    )
                    .position(
                        x: isFlipped ? centerX : sourceX,
                        y: isFlipped ? centerY : sourceY
                    )
                }
            }
        }
        .animation(.spring(response: 0.42, dampingFraction: 0.9), value: isFlipped)
        .onChange(of: article) { _, newValue in
            if let newValue {
                displayedArticle = newValue
                originFrame = sourceFrame
                checkIfSaved(pageId: newValue.id)
                flipIn()
            }
        }
        .fullScreenCover(isPresented: $showReader) {
            if let displayed = displayedArticle, let content = readerContent {
                ReaderView(article: displayed, content: content)
            }
        }
        .onChange(of: showReader) { _, showing in
            if !showing {
                resetState()
            }
        }
    }

    // MARK: - Animation

    private func flipIn() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.02) {
            isFlipped = true
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.20) {
            showBack = true
        }
    }

    private func dismissFlip() {
        isFlipped = false
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) {
            showBack = false
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) {
            resetState()
        }
    }

    private func resetState() {
        displayedArticle = nil
        article = nil
        isFlipped = false
        showBack = false
        readerContent = nil
        isLoadingContent = false
        isSaved = false
        originFrame = .zero
    }

    // MARK: - Front Face (Book Cover)
    // Uses GeometryReader so proportions match the actual frame at any size

    private func coverFront(article: Article) -> some View {
        let colors = article.coverGradientColors
        return GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height

            ZStack {
                // Gradient background
                Rectangle()
                    .fill(
                        LinearGradient(
                            colors: [Color(hex: colors.primary), Color(hex: colors.secondary)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )

                // Thumbnail (cached from book cover)
                if let url = article.thumbnailURL {
                    AsyncImage(url: url) { phase in
                        if case .success(let image) = phase {
                            image
                                .resizable()
                                .aspectRatio(contentMode: .fill)
                                .frame(width: w, height: h)
                                .clipped()
                        }
                    }
                } else {
                    // Text cover — same proportions as BookCoverView.coverOverlay
                    VStack(spacing: 8) {
                        Spacer()
                        Rectangle()
                            .fill(.white.opacity(0.3))
                            .frame(width: w * 0.6, height: 1)
                        Text(article.displayTitle)
                            .font(.system(size: min(14, w * 0.12), weight: .semibold, design: .serif))
                            .foregroundStyle(.white.opacity(0.9))
                            .multilineTextAlignment(.center)
                            .lineLimit(4)
                            .padding(.horizontal, 8)
                        Rectangle()
                            .fill(.white.opacity(0.3))
                            .frame(width: w * 0.4, height: 1)
                        Spacer()
                        Spacer()
                    }
                }

                // Spine highlight
                HStack(spacing: 0) {
                    LinearGradient(
                        colors: [.white.opacity(0.25), .white.opacity(0.05), .clear],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                    .frame(width: 8)
                    Spacer()
                }

                // Edge darkening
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
            }
        }
    }

    // MARK: - Back Face (Article Preview)

    private func previewBack(article: Article) -> some View {
        ZStack {
            Color(red: 0.14, green: 0.10, blue: 0.08)

            ScrollView {
                VStack(spacing: 0) {
                    // Hero: use thumbnailURL (already cached from book cover)
                    if let url = article.thumbnailURL {
                        AsyncImage(url: url) { phase in
                            if case .success(let image) = phase {
                                image
                                    .resizable()
                                    .aspectRatio(contentMode: .fill)
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 240)
                                    .clipped()
                                    .overlay(
                                        LinearGradient(
                                            colors: [.clear, Color(red: 0.14, green: 0.10, blue: 0.08)],
                                            startPoint: .center,
                                            endPoint: .bottom
                                        )
                                    )
                            }
                        }
                    } else {
                        let colors = article.coverGradientColors
                        LinearGradient(
                            colors: [Color(hex: colors.primary), Color(hex: colors.secondary)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                        .frame(height: 140)
                        .overlay(
                            LinearGradient(
                                colors: [.clear, Color(red: 0.14, green: 0.10, blue: 0.08)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                    }

                    VStack(alignment: .leading, spacing: 16) {
                        Text(article.displayTitle)
                            .font(.system(size: 26, weight: .bold, design: .serif))
                            .foregroundStyle(Color(red: 0.92, green: 0.87, blue: 0.78))

                        Rectangle()
                            .fill(
                                LinearGradient(
                                    colors: [
                                        Color(red: 0.65, green: 0.50, blue: 0.35),
                                        Color(red: 0.65, green: 0.50, blue: 0.35).opacity(0),
                                    ],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .frame(height: 1)

                        Text(article.extract)
                            .font(.system(size: 15, design: .serif))
                            .foregroundStyle(Color(red: 0.75, green: 0.70, blue: 0.62))
                            .lineSpacing(5)

                        Spacer(minLength: 80)
                    }
                    .padding(.horizontal, 24)
                    .padding(.top, 16)
                }
            }

            // Close button
            VStack {
                HStack {
                    Spacer()
                    Button {
                        dismissFlip()
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 28))
                            .foregroundStyle(.white.opacity(0.5))
                            .shadow(color: .black.opacity(0.3), radius: 4)
                    }
                    .padding(16)
                }
                Spacer()
            }

            // Bottom action bar
            VStack {
                Spacer()
                actionBar(article: article)
            }
        }
    }

    // MARK: - Action Bar

    private func actionBar(article: Article) -> some View {
        HStack(spacing: 14) {
            Button {
                withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) {
                    toggleSaved(article: article)
                }
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: isSaved ? "heart.fill" : "heart")
                        .symbolEffect(.bounce, value: isSaved)
                    Text(isSaved ? "Saved" : "Save")
                }
                .font(.system(size: 15, weight: .semibold, design: .serif))
                .foregroundStyle(isSaved
                    ? Color(red: 0.85, green: 0.35, blue: 0.35)
                    : Color(red: 0.85, green: 0.75, blue: 0.60))
                .padding(.horizontal, 20)
                .padding(.vertical, 12)
                .background(
                    Capsule()
                        .fill(Color.white.opacity(0.08))
                        .overlay(
                            Capsule()
                                .strokeBorder(Color.white.opacity(0.1), lineWidth: 1)
                        )
                )
            }

            Button {
                loadAndRead(article: article)
            } label: {
                HStack(spacing: 6) {
                    if isLoadingContent {
                        ProgressView()
                            .tint(.white)
                            .scaleEffect(0.8)
                    } else {
                        Image(systemName: "book.fill")
                    }
                    Text("Read")
                }
                .font(.system(size: 15, weight: .semibold, design: .serif))
                .foregroundStyle(.white)
                .padding(.horizontal, 28)
                .padding(.vertical, 12)
                .background(
                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [
                                    Color(red: 0.55, green: 0.36, blue: 0.22),
                                    Color(red: 0.45, green: 0.28, blue: 0.15),
                                ],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        .shadow(color: .black.opacity(0.3), radius: 6, y: 3)
                )
            }
            .disabled(isLoadingContent)
        }
        .padding(.vertical, 16)
        .padding(.horizontal, 20)
        .frame(maxWidth: .infinity)
        .background(
            LinearGradient(
                colors: [
                    Color(red: 0.14, green: 0.10, blue: 0.08).opacity(0),
                    Color(red: 0.14, green: 0.10, blue: 0.08),
                    Color(red: 0.14, green: 0.10, blue: 0.08),
                ],
                startPoint: .top,
                endPoint: .bottom
            )
        )
    }

    // MARK: - Data Actions

    private func checkIfSaved(pageId: Int) {
        let descriptor = FetchDescriptor<SavedArticle>(
            predicate: #Predicate { $0.pageId == pageId }
        )
        isSaved = ((try? modelContext.fetchCount(descriptor)) ?? 0) > 0
    }

    private func toggleSaved(article: Article) {
        let pageId = article.id
        let descriptor = FetchDescriptor<SavedArticle>(
            predicate: #Predicate<SavedArticle> { $0.pageId == pageId }
        )

        if let existing = try? modelContext.fetch(descriptor).first {
            modelContext.delete(existing)
            isSaved = false
        } else {
            let saved = SavedArticle(
                title: article.title,
                pageId: article.id,
                thumbnailURLString: article.thumbnailURL?.absoluteString,
                originalImageURLString: article.originalImageURL?.absoluteString,
                extract: article.extract
            )
            modelContext.insert(saved)
            isSaved = true
        }
    }

    private func loadAndRead(article: Article) {
        isLoadingContent = true
        Task {
            do {
                let content = try await WikipediaService.getFullContent(title: article.title)
                readerContent = content

                let pageId = article.id
                let descriptor = FetchDescriptor<SavedArticle>(
                    predicate: #Predicate<SavedArticle> { $0.pageId == pageId }
                )
                if let saved = try? modelContext.fetch(descriptor).first {
                    saved.fullContent = content
                }

                isLoadingContent = false
                showReader = true
            } catch {
                isLoadingContent = false
            }
        }
    }
}
