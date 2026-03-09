import SwiftUI
import SwiftData

struct ArticlePreviewSheet: View {
    let article: Article

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(ReadingSettings.self) private var settings

    @State private var isLoadingContent = false
    @State private var fullContent: String?
    @State private var showReader = false
    @State private var appearAnimation = false
    @State private var isSaved = false

    @Query private var savedArticles: [SavedArticle]

    init(article: Article) {
        self.article = article
        let pageId = article.id
        _savedArticles = Query(filter: #Predicate<SavedArticle> { $0.pageId == pageId })
    }

    var body: some View {
        NavigationStack {
            ZStack {
                // Background
                Color(red: 0.14, green: 0.10, blue: 0.08)
                    .ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 0) {
                        // Hero image
                        heroImage
                            .scaleEffect(appearAnimation ? 1.0 : 0.9)
                            .opacity(appearAnimation ? 1.0 : 0.0)

                        // Content
                        VStack(alignment: .leading, spacing: 20) {
                            // Title
                            Text(article.displayTitle)
                                .font(.system(size: 32, weight: .bold, design: .serif))
                                .foregroundStyle(Color(red: 0.92, green: 0.87, blue: 0.78))
                                .offset(y: appearAnimation ? 0 : 20)
                                .opacity(appearAnimation ? 1 : 0)

                            // Divider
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

                            // Extract
                            Text(article.extract)
                                .font(.system(size: 17, design: .serif))
                                .foregroundStyle(Color(red: 0.75, green: 0.70, blue: 0.62))
                                .lineSpacing(6)
                                .offset(y: appearAnimation ? 0 : 20)
                                .opacity(appearAnimation ? 1 : 0)

                            Spacer(minLength: 100)
                        }
                        .padding(.horizontal, 30)
                        .padding(.top, 24)
                    }
                }

                // Bottom action bar
                VStack {
                    Spacer()

                    actionBar
                        .offset(y: appearAnimation ? 0 : 60)
                        .opacity(appearAnimation ? 1 : 0)
                }
            }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 24))
                            .foregroundStyle(Color.white.opacity(0.5))
                    }
                }
            }
            .toolbarBackground(.hidden, for: .navigationBar)
        }
        .onAppear {
            withAnimation(.spring(response: 0.6, dampingFraction: 0.8).delay(0.1)) {
                appearAnimation = true
            }
            isSaved = !savedArticles.isEmpty
        }
        .fullScreenCover(isPresented: $showReader) {
            if let content = fullContent {
                ReaderView(article: article, content: content)
            }
        }
    }

    private var heroImage: some View {
        Group {
            if let url = article.originalImageURL ?? article.thumbnailURL {
                AsyncImage(url: url) { phase in
                    switch phase {
                    case .success(let image):
                        image
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                            .frame(maxWidth: .infinity)
                            .frame(height: 320)
                            .clipped()
                            .overlay(
                                LinearGradient(
                                    colors: [
                                        .clear,
                                        Color(red: 0.14, green: 0.10, blue: 0.08),
                                    ],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                    default:
                        placeholderHero
                    }
                }
            } else {
                placeholderHero
            }
        }
    }

    private var placeholderHero: some View {
        let colors = article.coverGradientColors
        return Rectangle()
            .fill(
                LinearGradient(
                    colors: [Color(hex: colors.primary), Color(hex: colors.secondary)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .frame(height: 200)
            .overlay(
                LinearGradient(
                    colors: [.clear, Color(red: 0.14, green: 0.10, blue: 0.08)],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
    }

    private var actionBar: some View {
        HStack(spacing: 16) {
            // Save to Library button
            Button {
                withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) {
                    toggleSaved()
                }
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: isSaved ? "heart.fill" : "heart")
                        .symbolEffect(.bounce, value: isSaved)
                    Text(isSaved ? "In Library" : "Save to Library")
                }
                .font(.system(size: 16, weight: .semibold, design: .serif))
                .foregroundStyle(isSaved
                    ? Color(red: 0.85, green: 0.35, blue: 0.35)
                    : Color(red: 0.85, green: 0.75, blue: 0.60))
                .padding(.horizontal, 24)
                .padding(.vertical, 14)
                .background(
                    Capsule()
                        .fill(Color.white.opacity(0.08))
                        .overlay(
                            Capsule()
                                .strokeBorder(Color.white.opacity(0.1), lineWidth: 1)
                        )
                )
            }

            // Read button
            Button {
                loadAndRead()
            } label: {
                HStack(spacing: 8) {
                    if isLoadingContent {
                        ProgressView()
                            .tint(.white)
                            .scaleEffect(0.8)
                    } else {
                        Image(systemName: "book.fill")
                    }
                    Text("Read")
                }
                .font(.system(size: 16, weight: .semibold, design: .serif))
                .foregroundStyle(.white)
                .padding(.horizontal, 32)
                .padding(.vertical, 14)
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
                        .shadow(color: .black.opacity(0.3), radius: 8, y: 4)
                )
            }
            .disabled(isLoadingContent)
        }
        .padding(.horizontal, 30)
        .padding(.vertical, 20)
        .background(
            LinearGradient(
                colors: [
                    Color(red: 0.14, green: 0.10, blue: 0.08).opacity(0),
                    Color(red: 0.14, green: 0.10, blue: 0.08),
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()
        )
    }

    private func toggleSaved() {
        if let existing = savedArticles.first {
            modelContext.delete(existing)
            isSaved = false
        } else {
            let saved = SavedArticle(
                title: article.title,
                pageId: article.id,
                thumbnailURLString: article.thumbnailURL?.absoluteString,
                originalImageURLString: article.originalImageURL?.absoluteString,
                extract: article.extract,
                fullContent: fullContent
            )
            modelContext.insert(saved)
            isSaved = true

            Task {
                // Fetch thumbnail image
                if let url = article.thumbnailURL ?? article.originalImageURL {
                    if let (data, _) = try? await URLSession.shared.data(from: url) {
                        saved.thumbnailImageData = data
                    }
                }
                // Fetch full content if not already loaded
                if fullContent == nil {
                    if let content = try? await WikipediaService.getFullContent(title: article.title) {
                        saved.fullContent = content
                    }
                }
                try? modelContext.save()
            }
        }
        try? modelContext.save()
    }

    private func loadAndRead() {
        // Use cached content from SwiftData if available
        if let cached = savedArticles.first?.fullContent {
            fullContent = cached
            showReader = true
            return
        }

        isLoadingContent = true
        Task {
            do {
                let content = try await WikipediaService.getFullContent(title: article.title)
                fullContent = content

                // Cache content in SwiftData if saved
                if let saved = savedArticles.first {
                    saved.fullContent = content
                    try? modelContext.save()
                }

                isLoadingContent = false
                showReader = true
            } catch {
                isLoadingContent = false
            }
        }
    }
}
