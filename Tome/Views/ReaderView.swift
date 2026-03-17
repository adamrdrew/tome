import SwiftUI
import SwiftData

struct ReaderView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(ReadingSettings.self) private var settings
    @Environment(\.modelContext) private var modelContext

    @State private var openArticles: [OpenArticle]
    @State private var activeArticleID: UUID
    @State private var showControls = true
    @State private var showSettings = false
    @State private var isLoadingLink = false
    @State private var tabsExpanded = false

    private let tabAreaWidth: CGFloat = 200
    private let tabPeekWidth: CGFloat = 14

    init(article: Article, content: String) {
        let initial = OpenArticle(article: article, content: content)
        _openArticles = State(initialValue: [initial])
        _activeArticleID = State(initialValue: initial.id)
    }

    private var activeIndex: Int? {
        openArticles.firstIndex(where: { $0.id == activeArticleID })
    }

    private var activeArticle: OpenArticle? {
        guard let idx = activeIndex else { return nil }
        return openArticles[idx]
    }

    private var hasTabs: Bool {
        openArticles.count >= 2
    }

    var body: some View {
        GeometryReader { geo in
            let screenWidth = geo.size.width
            let shift: CGFloat = hasTabs
                ? (tabsExpanded ? tabAreaWidth : tabPeekWidth)
                : 0

            HStack(spacing: 0) {
                // Content area
                ZStack {
                    settings.theme.backgroundColor

                    if let article = activeArticle, let idx = activeIndex {
                        ArticleWebView(
                            title: article.article.displayTitle,
                            htmlContent: article.content,
                            fontSize: settings.fontSize,
                            fontFamily: settings.serifFont.cssName,
                            lineSpacing: settings.lineSpacing,
                            themeBg: settings.theme.cssBackgroundColor,
                            themeText: settings.theme.cssTextColor,
                            themeSecondary: settings.theme.cssSecondaryTextColor,
                            currentPage: $openArticles[idx].currentPage,
                            totalPages: $openArticles[idx].totalPages,
                            onCenterTapped: {
                                withAnimation(.easeInOut(duration: 0.25)) {
                                    showControls.toggle()
                                }
                            },
                            onLinkTapped: { title in
                                loadLinkedArticle(title: title)
                            }
                        )
                        .id(activeArticleID)
                        .allowsHitTesting(!tabsExpanded)
                    }

                    // Floating controls (hidden when tabs expanded)
                    if !tabsExpanded {
                        floatingControls
                    }

                    // Dim overlay when tabs expanded — tap to collapse
                    if tabsExpanded {
                        Color.black.opacity(0.08)
                            .onTapGesture {
                                withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) {
                                    tabsExpanded = false
                                }
                            }
                    }
                }
                .frame(width: screenWidth)

                // Tab area
                if hasTabs {
                    ArticleTabBar(
                        articles: openArticles,
                        activeID: activeArticleID,
                        onSelect: { id in
                            withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) {
                                if id != activeArticleID {
                                    switchToArticle(id)
                                }
                                tabsExpanded = false
                            }
                        },
                        onClose: { id in
                            withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) {
                                closeArticle(id)
                            }
                        }
                    )
                    .frame(width: tabAreaWidth)
                    .allowsHitTesting(tabsExpanded)
                    .overlay {
                        // When collapsed, the peek strip acts as a tap target to expand
                        if !tabsExpanded {
                            Color.clear
                                .contentShape(Rectangle())
                                .onTapGesture {
                                    withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) {
                                        tabsExpanded = true
                                    }
                                }
                        }
                    }
                }
            }
            .offset(x: -shift)
            .animation(.spring(response: 0.4, dampingFraction: 0.85), value: tabsExpanded)
            .animation(.spring(response: 0.4, dampingFraction: 0.85), value: hasTabs)
        }
        .ignoresSafeArea()
        .onAppear { loadBookmark() }
        .onChange(of: activeArticle?.currentPage) { saveBookmark() }
        .sheet(isPresented: $showSettings) {
            SettingsSheet()
                .presentationDetents([.medium])
        }
        .statusBarHidden(!showControls)
        .overlay {
            if isLoadingLink {
                Color.black.opacity(0.3)
                    .ignoresSafeArea()
                ProgressView()
                    .controlSize(.large)
                    .tint(.white)
            }
        }
    }

    // MARK: - Floating Controls

    private var floatingControls: some View {
        ZStack {
            // Top-right: dismiss button
            VStack {
                HStack {
                    Spacer()
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(settings.theme.textColor)
                            .frame(width: 40, height: 40)
                            .background(settings.theme.backgroundColor.opacity(0.85), in: Circle())
                            .shadow(color: .black.opacity(0.15), radius: 6, y: 2)
                    }
                    .padding(.trailing, 20)
                    .padding(.top, 12)
                }
                Spacer()
            }

            // Bottom controls
            VStack {
                Spacer()
                HStack(alignment: .bottom) {
                    Spacer()

                    // Page indicator capsule
                    if let article = activeArticle, article.totalPages > 1 {
                        Text("Page \(max(1, article.currentPage)) of \(article.totalPages)")
                            .font(.system(size: 12, weight: .medium, design: .serif))
                            .foregroundStyle(settings.theme.secondaryTextColor)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 7)
                            .background(
                                Capsule()
                                    .fill(settings.theme.backgroundColor.opacity(0.85))
                                    .shadow(color: .black.opacity(0.12), radius: 6, y: 2)
                            )
                    }

                    Spacer()

                    // Settings button
                    Button {
                        showSettings = true
                    } label: {
                        Image(systemName: "textformat.size")
                            .font(.system(size: 15, weight: .medium))
                            .foregroundStyle(settings.theme.textColor)
                            .frame(width: 40, height: 40)
                            .background(settings.theme.backgroundColor.opacity(0.85), in: Circle())
                            .shadow(color: .black.opacity(0.15), radius: 6, y: 2)
                    }
                    .padding(.trailing, 20)
                }
                .padding(.bottom, 20)
            }
        }
        .opacity(showControls ? 1 : 0)
        .allowsHitTesting(showControls)
        .animation(.easeInOut(duration: 0.25), value: showControls)
    }

    // MARK: - Multi-Article Management

    private func switchToArticle(_ id: UUID) {
        guard id != activeArticleID else { return }
        saveBookmark()
        activeArticleID = id
        loadBookmark()
    }

    private func closeArticle(_ id: UUID) {
        guard let idx = openArticles.firstIndex(where: { $0.id == id }) else { return }

        if openArticles.count == 1 {
            dismiss()
            return
        }

        let wasActive = id == activeArticleID
        openArticles.remove(at: idx)

        if openArticles.count < 2 {
            tabsExpanded = false
        }

        if wasActive {
            let newIdx = min(idx, openArticles.count - 1)
            activeArticleID = openArticles[newIdx].id
            loadBookmark()
        }
    }

    // MARK: - Link Loading

    private func loadLinkedArticle(title: String) {
        guard !isLoadingLink else { return }
        isLoadingLink = true
        Task {
            do {
                let article = try await WikipediaService.getSummary(title: title)
                let content = try await WikipediaService.getFullContent(title: title)
                let newOpen = OpenArticle(article: article, content: content)
                saveBookmark()
                openArticles.append(newOpen)
                activeArticleID = newOpen.id
            } catch {
                print("Failed to load linked article: \(error)")
            }
            isLoadingLink = false
        }
    }

    // MARK: - Bookmarks

    private func loadBookmark() {
        guard let article = activeArticle, let idx = activeIndex else { return }
        let pageId = article.article.id
        var descriptor = FetchDescriptor<SavedArticle>(
            predicate: #Predicate { $0.pageId == pageId }
        )
        descriptor.fetchLimit = 1
        if let saved = try? modelContext.fetch(descriptor).first, saved.bookmarkPage > 0 {
            openArticles[idx].currentPage = saved.bookmarkPage
        }
    }

    private func saveBookmark() {
        guard let article = activeArticle else { return }
        let pageId = article.article.id
        var descriptor = FetchDescriptor<SavedArticle>(
            predicate: #Predicate { $0.pageId == pageId }
        )
        descriptor.fetchLimit = 1
        if let saved = try? modelContext.fetch(descriptor).first {
            saved.bookmarkPage = article.currentPage
            try? modelContext.save()
        }
    }
}
