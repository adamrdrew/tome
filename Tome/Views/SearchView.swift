import SwiftUI

struct SearchView: View {
    @State private var searchText = ""
    @State private var results: [Article] = []
    @State private var isSearching = false
    @State private var hasSearched = false
    @State private var selectedArticle: Article?
    @State private var showingPreview = false
    @State private var searchTask: Task<Void, Never>?

    let booksPerShelf: Int

    var body: some View {
        VStack(spacing: 0) {
            // Search field
            searchBar
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 12)

            // Results
            if isSearching {
                loadingView
            } else if results.isEmpty && hasSearched {
                noResultsView
            } else if !results.isEmpty {
                resultsGrid
            } else {
                suggestionsView
            }
        }
    }

    private var searchBar: some View {
        HStack(spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(Color(red: 0.65, green: 0.55, blue: 0.45))
                    .font(.system(size: 16, weight: .medium))

                TextField("Search Wikipedia...", text: $searchText)
                    .font(.system(size: 17, design: .serif))
                    .foregroundStyle(Color(red: 0.90, green: 0.85, blue: 0.75))
                    .autocorrectionDisabled()
                    .onSubmit { performSearch() }

                if !searchText.isEmpty {
                    Button {
                        withAnimation(.spring(response: 0.3)) {
                            searchText = ""
                            results = []
                            hasSearched = false
                        }
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(Color(red: 0.65, green: 0.55, blue: 0.45))
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color.black.opacity(0.3))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .strokeBorder(Color.white.opacity(0.08), lineWidth: 1)
                    )
            )

            if !searchText.isEmpty {
                Button("Search") { performSearch() }
                    .font(.system(size: 16, weight: .semibold, design: .serif))
                    .foregroundStyle(Color(red: 0.85, green: 0.75, blue: 0.60))
                    .transition(.move(edge: .trailing).combined(with: .opacity))
            }
        }
        .animation(.spring(response: 0.35), value: searchText.isEmpty)
    }

    private var loadingView: some View {
        VStack(spacing: 20) {
            Spacer()
            ProgressView()
                .tint(Color(red: 0.85, green: 0.75, blue: 0.60))
                .scaleEffect(1.2)
            Text("Searching the archives...")
                .font(.system(size: 16, design: .serif))
                .foregroundStyle(Color(red: 0.65, green: 0.55, blue: 0.45))
            Spacer()
        }
    }

    private var noResultsView: some View {
        VStack(spacing: 16) {
            Spacer()
            Image(systemName: "text.page.badge.magnifyingglass")
                .font(.system(size: 48))
                .foregroundStyle(Color(red: 0.55, green: 0.45, blue: 0.35))
            Text("No articles found")
                .font(.system(size: 20, weight: .medium, design: .serif))
                .foregroundStyle(Color(red: 0.75, green: 0.65, blue: 0.55))
            Text("Try a different search term")
                .font(.system(size: 15, design: .serif))
                .foregroundStyle(Color(red: 0.55, green: 0.45, blue: 0.35))
            Spacer()
        }
    }

    private var suggestionsView: some View {
        VStack(spacing: 20) {
            Spacer()
            Image(systemName: "book.and.wrench")
                .font(.system(size: 48))
                .foregroundStyle(
                    LinearGradient(
                        colors: [
                            Color(red: 0.85, green: 0.75, blue: 0.60),
                            Color(red: 0.65, green: 0.50, blue: 0.35),
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )

            Text("Discover Knowledge")
                .font(.system(size: 24, weight: .medium, design: .serif))
                .foregroundStyle(Color(red: 0.85, green: 0.75, blue: 0.60))

            Text("Search for any topic on Wikipedia\nand read it like a beautiful book.")
                .font(.system(size: 15, design: .serif))
                .foregroundStyle(Color(red: 0.55, green: 0.45, blue: 0.35))
                .multilineTextAlignment(.center)

            // Quick suggestion chips
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 140))], spacing: 10) {
                ForEach(suggestions, id: \.self) { suggestion in
                    Button {
                        searchText = suggestion
                        performSearch()
                    } label: {
                        Text(suggestion)
                            .font(.system(size: 14, design: .serif))
                            .foregroundStyle(Color(red: 0.85, green: 0.75, blue: 0.60))
                            .padding(.horizontal, 16)
                            .padding(.vertical, 8)
                            .background(
                                Capsule()
                                    .fill(Color.white.opacity(0.08))
                                    .overlay(
                                        Capsule()
                                            .strokeBorder(Color.white.opacity(0.06), lineWidth: 1)
                                    )
                            )
                    }
                }
            }
            .padding(.horizontal, 40)
            .padding(.top, 8)

            Spacer()
        }
    }

    private var resultsGrid: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(spacing: 0) {
                ForEach(shelfChunks.indices, id: \.self) { index in
                    BookshelfRowView(
                        articles: shelfChunks[index],
                        bookWidth: 120,
                        bookHeight: 175,
                        onBookTapped: { article in
                            selectedArticle = article
                            showingPreview = true
                        }
                    )
                    .frame(height: 250)
                    .transition(.asymmetric(
                        insertion: .move(edge: .bottom).combined(with: .opacity),
                        removal: .opacity
                    ))
                }
            }
        }
        .sheet(item: $selectedArticle) { article in
            ArticlePreviewSheet(article: article)
        }
    }

    private var shelfChunks: [[Article]] {
        stride(from: 0, to: results.count, by: booksPerShelf).map {
            Array(results[$0..<min($0 + booksPerShelf, results.count)])
        }
    }

    private let suggestions = [
        "Ancient Rome", "Quantum Physics", "Marie Curie",
        "Renaissance Art", "Black Holes", "Norse Mythology",
        "Silk Road", "DNA", "Philosophy",
    ]

    private func performSearch() {
        searchTask?.cancel()

        guard !searchText.trimmingCharacters(in: .whitespaces).isEmpty else { return }

        isSearching = true
        hasSearched = true

        searchTask = Task {
            do {
                let articles = try await WikipediaService.search(query: searchText)
                if !Task.isCancelled {
                    withAnimation(.spring(response: 0.5, dampingFraction: 0.8)) {
                        results = articles
                        isSearching = false
                    }
                }
            } catch {
                if !Task.isCancelled {
                    withAnimation {
                        results = []
                        isSearching = false
                    }
                }
            }
        }
    }
}
