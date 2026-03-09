import SwiftUI
import SwiftData

enum AppTab: String, CaseIterable {
    case library = "Library"
    case search = "Search"

    var icon: String {
        switch self {
        case .library: "books.vertical"
        case .search: "magnifyingglass"
        }
    }
}

struct ContentView: View {
    @State private var selectedTab: AppTab = .library
    @State private var showSettings = false
    @State private var selectedArticle: Article?
    @State private var sourceBookFrame: CGRect = .zero
    @State private var hiddenBookId: Int?

    @Environment(ReadingSettings.self) private var settings

    var body: some View {
        GeometryReader { geo in
            let booksPerShelf = max(2, Int(geo.size.width / 150))

            ZStack {
                // Wood background
                WoodBackground()

                VStack(spacing: 0) {
                    // Top bar
                    topBar

                    // Content
                    switch selectedTab {
                    case .library:
                        LibraryView(
                            booksPerShelf: booksPerShelf,
                            onSelectArticle: { article, frame in
                                sourceBookFrame = frame
                                hiddenBookId = article.id
                                selectedArticle = article
                            }
                        )
                        .transition(.asymmetric(
                            insertion: .move(edge: .leading).combined(with: .opacity),
                            removal: .move(edge: .leading).combined(with: .opacity)
                        ))
                    case .search:
                        SearchView(
                            booksPerShelf: booksPerShelf,
                            onSelectArticle: { article, frame in
                                sourceBookFrame = frame
                                hiddenBookId = article.id
                                selectedArticle = article
                            }
                        )
                        .transition(.asymmetric(
                            insertion: .move(edge: .trailing).combined(with: .opacity),
                            removal: .move(edge: .trailing).combined(with: .opacity)
                        ))
                    }
                }

                // Book flip overlay
                BookFlipOverlay(article: $selectedArticle, sourceFrame: $sourceBookFrame)
            }
            .coordinateSpace(name: "content")
            .environment(\.hiddenBookId, hiddenBookId)
            .onChange(of: selectedArticle) { _, newValue in
                if newValue == nil {
                    hiddenBookId = nil
                }
            }
        }
        .sheet(isPresented: $showSettings) {
            SettingsSheet()
                .presentationDetents([.medium, .large])
        }
    }

    private var topBar: some View {
        HStack(spacing: 0) {
            // App title
            Text("Tome")
                .font(.system(size: 32, weight: .bold, design: .serif))
                .foregroundStyle(
                    LinearGradient(
                        colors: [
                            Color(red: 0.92, green: 0.82, blue: 0.65),
                            Color(red: 0.78, green: 0.65, blue: 0.45),
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .shadow(color: .black.opacity(0.3), radius: 2, y: 1)
                .padding(.leading, 24)

            Spacer()

            // Tab switcher
            HStack(spacing: 4) {
                ForEach(AppTab.allCases, id: \.self) { tab in
                    Button {
                        withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                            selectedTab = tab
                        }
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: tab.icon)
                                .font(.system(size: 14))
                            Text(tab.rawValue)
                                .font(.system(size: 14, weight: .medium, design: .serif))
                        }
                        .foregroundStyle(
                            selectedTab == tab
                                ? Color(red: 0.92, green: 0.82, blue: 0.65)
                                : Color(red: 0.65, green: 0.55, blue: 0.45)
                        )
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                        .background(
                            Capsule()
                                .fill(selectedTab == tab
                                    ? Color.white.opacity(0.10)
                                    : .clear)
                        )
                    }
                }
            }
            .padding(4)
            .background(
                Capsule()
                    .fill(Color.black.opacity(0.25))
                    .overlay(
                        Capsule()
                            .strokeBorder(Color.white.opacity(0.06), lineWidth: 1)
                    )
            )

            Spacer()

            // Settings button
            Button {
                showSettings = true
            } label: {
                Image(systemName: "gearshape")
                    .font(.system(size: 18))
                    .foregroundStyle(Color(red: 0.75, green: 0.65, blue: 0.50))
                    .padding(10)
                    .background(
                        Circle()
                            .fill(Color.black.opacity(0.2))
                            .overlay(
                                Circle()
                                    .strokeBorder(Color.white.opacity(0.06), lineWidth: 1)
                            )
                    )
            }
            .padding(.trailing, 24)
        }
        .padding(.vertical, 12)
        .background(
            LinearGradient(
                colors: [
                    Color(red: 0.18, green: 0.12, blue: 0.08).opacity(0.95),
                    Color(red: 0.18, green: 0.12, blue: 0.08).opacity(0.85),
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .shadow(color: .black.opacity(0.3), radius: 8, y: 4)
        )
    }
}
