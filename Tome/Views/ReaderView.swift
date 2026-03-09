import SwiftUI
import SwiftData
import UIKit

struct ReaderView: View {
    let article: Article
    let content: String

    @Environment(\.dismiss) private var dismiss
    @Environment(ReadingSettings.self) private var settings
    @Environment(\.modelContext) private var modelContext

    @State private var pages: [ReaderPage] = []
    @State private var currentPage = 0
    @State private var showControls = true
    @State private var showSettings = false
    @State private var pageSize: CGSize = .zero
    @State private var isPaginating = false
    @State private var imageCache: [URL: UIImage] = [:]
    @State private var failedImages: Set<URL> = []

    // NOTE: Use URLSession.shared for image downloads.
    // upload.wikimedia.org blocks custom User-Agents with 403.

    @Query private var savedArticles: [SavedArticle]

    init(article: Article, content: String) {
        self.article = article
        self.content = content
        let pageId = article.id
        _savedArticles = Query(filter: #Predicate<SavedArticle> { $0.pageId == pageId })
    }

    /// Total number of pages including title page
    private var totalPages: Int {
        pages.count + 1 // +1 for title page
    }

    var body: some View {
        GeometryReader { geo in
            ZStack {
                settings.theme.backgroundColor
                    .ignoresSafeArea()

                if pages.isEmpty {
                    VStack(spacing: 16) {
                        ProgressView()
                            .tint(settings.theme.secondaryTextColor)
                        Text("Preparing pages...")
                            .font(.system(size: 15, design: .serif))
                            .foregroundStyle(settings.theme.secondaryTextColor)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    // Page content with page curl animation
                    PageCurlView(
                        pageCount: totalPages,
                        currentPage: $currentPage,
                        onPageTurnStarted: {
                            withAnimation(.easeOut(duration: 0.25)) {
                                showControls = false
                            }
                        },
                        onCenterTapped: {
                            withAnimation(.easeInOut(duration: 0.25)) {
                                showControls.toggle()
                            }
                        }
                    ) { index in
                        AnyView(
                            self.fullPageContent(for: index)
                                .frame(width: geo.size.width, height: geo.size.height)
                                .background(settings.theme.backgroundColor)
                        )
                    }
                    .ignoresSafeArea()

                    // Controls overlay
                    controlsOverlay
                }
            }
            .onAppear {
                pageSize = geo.size
                loadBookmark()
                repaginate()
            }
            .onChange(of: geo.size) { _, newSize in
                pageSize = newSize
                repaginate()
            }
        }
        .ignoresSafeArea(edges: .bottom)
        .onChange(of: settings.fontSize) { repaginate() }
        .onChange(of: settings.fontFamily) { repaginate() }
        .onChange(of: settings.lineSpacing) { repaginate() }
        .onChange(of: settings.pageThemeRaw) { repaginate() }
        .onChange(of: currentPage) { saveBookmark() }
        .sheet(isPresented: $showSettings) {
            SettingsSheet()
                .presentationDetents([.medium])
        }
        .statusBarHidden(!showControls)
    }

    // MARK: - Title Page

    private var titlePage: some View {
        VStack(spacing: 0) {
            Spacer()

            VStack(spacing: 24) {
                // Decorative element
                HStack(spacing: 12) {
                    decorativeLine
                    Image(systemName: "book.fill")
                        .font(.system(size: 16))
                        .foregroundStyle(settings.theme.secondaryTextColor)
                    decorativeLine
                }

                Text(article.displayTitle)
                    .font(settings.titleFont)
                    .foregroundStyle(settings.theme.textColor)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 40)

                // Another decorative element
                HStack(spacing: 12) {
                    decorativeLine
                    Circle()
                        .fill(settings.theme.secondaryTextColor)
                        .frame(width: 5, height: 5)
                    decorativeLine
                }

                Text("From Wikipedia, the free encyclopedia")
                    .font(.system(size: 14, design: .serif))
                    .foregroundStyle(settings.theme.secondaryTextColor)
                    .italic()
            }

            Spacer()
            Spacer()

            Text("Swipe to begin reading")
                .font(.system(size: 13, design: .serif))
                .foregroundStyle(settings.theme.secondaryTextColor.opacity(0.6))
                .padding(.bottom, 40)
        }
    }

    private var decorativeLine: some View {
        Rectangle()
            .fill(settings.theme.secondaryTextColor.opacity(0.3))
            .frame(width: 60, height: 0.5)
    }

    // MARK: - Page Content

    @ViewBuilder
    private func fullPageContent(for index: Int) -> some View {
        if index == 0 {
            titlePage
        } else {
            let page = pages[index - 1]
            switch page {
            case .text(let attrString):
                textPageView(attrString: attrString, pageNumber: index)
            case .image(let url, let caption):
                imagePageView(url: url, caption: caption)
            }
        }
    }

    private func textPageView(attrString: NSAttributedString, pageNumber: Int) -> some View {
        VStack(spacing: 0) {
            AttributedTextView(attributedString: attrString)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 90)
                .padding(.top, 90)
                .padding(.bottom, 90)

            Spacer(minLength: 0)

            Text("\(pageNumber) of \(pages.count)")
                .font(.system(size: 12, design: .serif))
                .foregroundStyle(settings.theme.secondaryTextColor.opacity(0.6))
                .padding(.bottom, 20)
        }
    }

    private func imagePageView(url: URL, caption: String?) -> some View {
        VStack(spacing: 0) {
            Spacer()

            if let cached = imageCache[url] {
                Image(uiImage: cached)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(maxWidth: pageSize.width - 160, maxHeight: pageSize.height * 0.65)
                    .clipShape(RoundedRectangle(cornerRadius: 4))
                    .shadow(color: .black.opacity(0.15), radius: 12, y: 4)
            } else if failedImages.contains(url) {
                // Failed to load - show nothing, just the caption
                EmptyView()
            } else {
                ProgressView()
                    .tint(settings.theme.secondaryTextColor)
                    .onAppear { loadImage(url: url) }
            }

            if let caption {
                Text(caption)
                    .font(.system(size: 13, design: .serif))
                    .foregroundStyle(settings.theme.secondaryTextColor)
                    .italic()
                    .multilineTextAlignment(.center)
                    .lineLimit(4)
                    .padding(.horizontal, 60)
                    .padding(.top, 16)
            }

            Spacer()
        }
    }

    // MARK: - Controls Overlay

    private var controlsOverlay: some View {
        VStack {
            // Top bar
            topBar
                .offset(y: showControls ? 0 : -100)

            Spacer()

            // Bottom page scrubber
            if pages.count > 1 {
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
                in: 0...Double(pages.count),
                step: 1
            )
            .tint(Color(red: 0.55, green: 0.36, blue: 0.22))

            HStack {
                Text("Title Page")
                    .font(.system(size: 11, design: .serif))
                    .foregroundStyle(settings.theme.secondaryTextColor)
                Spacer()
                Text("Page \(max(1, currentPage)) of \(pages.count)")
                    .font(.system(size: 11, design: .serif))
                    .foregroundStyle(settings.theme.secondaryTextColor)
            }
        }
    }

    // MARK: - Helpers

    private var hasBookmark: Bool {
        savedArticles.first?.bookmarkPage ?? 0 > 0
    }

    private func repaginate() {
        guard pageSize != .zero else { return }

        isPaginating = true
        let font = settings.uiFont
        let spacing = settings.lineSpacing
        let size = pageSize
        let html = content
        let textColor = settings.theme.uiTextColor
        let headingColor = settings.theme.uiTextColor

        Task {
            let readerPages = await Task.detached {
                let blocks = HTMLContentParser.parse(html: html)
                return ContentBlockFormatter.format(
                    blocks: blocks,
                    bodyFont: font,
                    lineSpacing: spacing,
                    textColor: textColor,
                    headingColor: headingColor,
                    pageSize: size
                )
            }.value

            withAnimation(.easeInOut(duration: 0.3)) {
                pages = readerPages
                isPaginating = false
                if currentPage > pages.count {
                    currentPage = pages.count
                }
            }

            // Prefetch images
            prefetchImages()
        }
    }

    private func prefetchImages() {
        for page in pages {
            if case .image(let url, _) = page, imageCache[url] == nil {
                loadImage(url: url)
            }
        }
    }

    private func loadImage(url: URL) {
        guard imageCache[url] == nil, !failedImages.contains(url) else { return }
        Task.detached {
            do {
                let (data, _) = try await URLSession.shared.data(from: url)
                if let image = UIImage(data: data) {
                    await MainActor.run {
                        imageCache[url] = image
                    }
                } else {
                    await MainActor.run { failedImages.insert(url) }
                }
            } catch {
                await MainActor.run { failedImages.insert(url) }
            }
        }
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
