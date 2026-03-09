import SwiftUI
import SwiftData

struct ReaderView: View {
    let article: Article
    let content: String

    @Environment(\.dismiss) private var dismiss
    @Environment(ReadingSettings.self) private var settings
    @Environment(\.modelContext) private var modelContext

    @State private var pages: [String] = []
    @State private var currentPage = 0
    @State private var showControls = true
    @State private var showSettings = false
    @State private var pageSize: CGSize = .zero
    @State private var isPaginating = false

    @Query private var savedArticles: [SavedArticle]

    init(article: Article, content: String) {
        self.article = article
        self.content = content
        let pageId = article.id
        _savedArticles = Query(filter: #Predicate<SavedArticle> { $0.pageId == pageId })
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
                    // Page content
                    TabView(selection: $currentPage) {
                        // Title page
                        titlePage
                            .tag(0)

                        // Content pages
                        ForEach(pages.indices, id: \.self) { index in
                            pageView(for: pages[index], pageNumber: index + 1)
                                .tag(index + 1)
                        }
                    }
                    .tabViewStyle(.page(indexDisplayMode: .never))

                    // Tap zones for page turning
                    tapZones

                    // Controls overlay
                    if showControls {
                        controlsOverlay
                            .transition(.opacity.combined(with: .move(edge: .top)))
                    }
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
        .onChange(of: currentPage) { saveBookmark() }
        .sheet(isPresented: $showSettings) {
            SettingsSheet()
                .presentationDetents([.medium])
        }
        .statusBarHidden(!showControls)
        .animation(.easeInOut(duration: 0.25), value: showControls)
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

    // MARK: - Page View

    private func pageView(for text: String, pageNumber: Int) -> some View {
        VStack(spacing: 0) {
            // Page content
            ScrollView(.vertical, showsIndicators: false) {
                Text(text)
                    .font(settings.font)
                    .foregroundStyle(settings.theme.textColor)
                    .lineSpacing(settings.lineSpacing)
                    .kerning(0.3)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 90)
                    .padding(.top, 90)
                    .padding(.bottom, 90)
            }
            .scrollDisabled(true)

            Spacer(minLength: 0)

            // Page number
            Text("\(pageNumber) of \(pages.count)")
                .font(.system(size: 12, design: .serif))
                .foregroundStyle(settings.theme.secondaryTextColor.opacity(0.6))
                .padding(.bottom, 20)
        }
    }

    // MARK: - Tap Zones

    private var tapZones: some View {
        HStack(spacing: 0) {
            // Left tap - previous page
            Color.clear
                .contentShape(Rectangle())
                .onTapGesture {
                    if currentPage > 0 {
                        withAnimation(.easeInOut(duration: 0.3)) {
                            currentPage -= 1
                        }
                    }
                }
                .frame(maxWidth: .infinity)

            // Center tap - toggle controls
            Color.clear
                .contentShape(Rectangle())
                .onTapGesture {
                    withAnimation(.easeInOut(duration: 0.25)) {
                        showControls.toggle()
                    }
                }
                .frame(width: 200)

            // Right tap - next page
            Color.clear
                .contentShape(Rectangle())
                .onTapGesture {
                    if currentPage < pages.count {
                        withAnimation(.easeInOut(duration: 0.3)) {
                            currentPage += 1
                        }
                    }
                }
                .frame(maxWidth: .infinity)
        }
    }

    // MARK: - Controls Overlay

    private var controlsOverlay: some View {
        VStack {
            // Top bar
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
                    // Bookmark button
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

                    // Settings button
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

            Spacer()

            // Bottom page scrubber
            if pages.count > 1 {
                pageScrubber
                    .padding(.horizontal, 20)
                    .padding(.vertical, 12)
                    .background(
                        settings.theme.backgroundColor.opacity(0.95)
                            .shadow(color: .black.opacity(0.1), radius: 8, y: -4)
                    )
            }
        }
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
        let text = content

        Task {
            let paginatedPages = await Task.detached {
                TextPaginator.paginate(
                    text: text,
                    pageSize: size,
                    font: font,
                    lineSpacing: spacing
                )
            }.value

            withAnimation(.easeInOut(duration: 0.3)) {
                pages = paginatedPages
                isPaginating = false
                if currentPage > pages.count {
                    currentPage = pages.count
                }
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
        }
    }
}
