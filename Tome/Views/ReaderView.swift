import SwiftUI
import SwiftData

struct ReaderView: View {
    let article: Article
    let content: String

    @Environment(\.dismiss) private var dismiss
    @Environment(ReadingSettings.self) private var settings
    @Environment(\.modelContext) private var modelContext

    @State private var currentPage = 0
    @State private var totalPages = 1
    @State private var showControls = true
    @State private var showSettings = false

    @Query private var savedArticles: [SavedArticle]

    init(article: Article, content: String) {
        self.article = article
        self.content = content
        let pageId = article.id
        _savedArticles = Query(filter: #Predicate<SavedArticle> { $0.pageId == pageId })
    }

    var body: some View {
        ZStack {
            settings.theme.backgroundColor
                .ignoresSafeArea()

            ArticleWebView(
                title: article.displayTitle,
                htmlContent: content,
                fontSize: settings.fontSize,
                fontFamily: settings.serifFont.cssName,
                lineSpacing: settings.lineSpacing,
                themeBg: settings.theme.cssBackgroundColor,
                themeText: settings.theme.cssTextColor,
                themeSecondary: settings.theme.cssSecondaryTextColor,
                currentPage: $currentPage,
                totalPages: $totalPages,
                onCenterTapped: {
                    withAnimation(.easeInOut(duration: 0.25)) {
                        showControls.toggle()
                    }
                }
            )
            .ignoresSafeArea()

            controlsOverlay
        }
        .onAppear { loadBookmark() }
        .onChange(of: currentPage) { saveBookmark() }
        .sheet(isPresented: $showSettings) {
            SettingsSheet()
                .presentationDetents([.medium])
        }
        .statusBarHidden(!showControls)
    }

    // MARK: - Controls Overlay

    private var controlsOverlay: some View {
        VStack {
            topBar
                .offset(y: showControls ? 0 : -100)

            Spacer()

            if totalPages > 1 {
                bottomBar
                    .offset(y: showControls ? 0 : 100)
            }
        }
        .allowsHitTesting(showControls)
        .animation(.easeInOut(duration: 0.25), value: showControls)
    }

    private var topBar: some View {
        HStack {
            Button {
                dismiss()
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "chevron.left")
                    Text("Library")
                }
                .font(.system(size: 16, design: .serif))
                .foregroundStyle(settings.theme.textColor)
            }

            Spacer()

            Text(article.displayTitle)
                .font(.system(size: 15, weight: .medium, design: .serif))
                .foregroundStyle(settings.theme.secondaryTextColor)
                .lineLimit(1)

            Spacer()

            HStack(spacing: 16) {
                Button {
                    withAnimation(.spring(response: 0.3)) {
                        saveBookmark()
                    }
                } label: {
                    Image(systemName: hasBookmark ? "bookmark.fill" : "bookmark")
                        .font(.system(size: 18))
                        .foregroundStyle(hasBookmark
                            ? Color(red: 0.85, green: 0.55, blue: 0.25)
                            : settings.theme.textColor)
                        .symbolEffect(.bounce, value: hasBookmark)
                }

                Button {
                    showSettings = true
                } label: {
                    Image(systemName: "textformat.size")
                        .font(.system(size: 18))
                        .foregroundStyle(settings.theme.textColor)
                }
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
        .background(
            settings.theme.backgroundColor.opacity(0.95)
                .shadow(color: .black.opacity(0.1), radius: 8, y: 4)
        )
    }

    private var bottomBar: some View {
        pageScrubber
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
            .background(
                settings.theme.backgroundColor.opacity(0.95)
                    .shadow(color: .black.opacity(0.1), radius: 8, y: -4)
            )
    }

    private var pageScrubber: some View {
        VStack(spacing: 8) {
            Slider(
                value: Binding(
                    get: { Double(currentPage) },
                    set: { currentPage = Int($0) }
                ),
                in: 0...Double(max(1, totalPages - 1)),
                step: 1
            )
            .tint(Color(red: 0.55, green: 0.36, blue: 0.22))

            HStack {
                Text("Title Page")
                    .font(.system(size: 11, design: .serif))
                    .foregroundStyle(settings.theme.secondaryTextColor)
                Spacer()
                Text("Page \(max(1, currentPage)) of \(totalPages)")
                    .font(.system(size: 11, design: .serif))
                    .foregroundStyle(settings.theme.secondaryTextColor)
            }
        }
    }

    // MARK: - Helpers

    private var hasBookmark: Bool {
        savedArticles.first?.bookmarkPage ?? 0 > 0
    }

    private func loadBookmark() {
        if let saved = savedArticles.first, saved.bookmarkPage > 0 {
            currentPage = saved.bookmarkPage
        }
    }

    private func saveBookmark() {
        if let saved = savedArticles.first {
            saved.bookmarkPage = currentPage
            try? modelContext.save()
        }
    }
}
