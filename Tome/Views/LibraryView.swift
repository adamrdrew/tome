import SwiftUI
import SwiftData

struct LibraryView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \SavedArticle.dateAdded, order: .reverse) private var savedArticles: [SavedArticle]

    @State private var selectedArticle: Article?
    @State private var showingPreview = false
    @State private var showingReader = false
    @State private var readerArticle: Article?
    @State private var readerContent: String?

    let booksPerShelf: Int

    var body: some View {
        if savedArticles.isEmpty {
            emptyLibrary
        } else {
            ScrollView(.vertical, showsIndicators: false) {
                VStack(spacing: 0) {
                    ForEach(shelfChunks.indices, id: \.self) { index in
                        BookshelfRowView(
                            articles: shelfChunks[index],
                            bookWidth: bookWidth,
                            bookHeight: bookHeight,
                            onBookTapped: { article in
                                selectedArticle = article
                                showingPreview = true
                            }
                        )
                        .frame(height: shelfHeight)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                    }

                    // Extra empty shelves for aesthetic
                    ForEach(0..<max(0, 3 - shelfChunks.count), id: \.self) { _ in
                        emptyShelf
                            .frame(height: shelfHeight)
                    }
                }
            }
        }
    }

    private var bookWidth: CGFloat { 120 }
    private var bookHeight: CGFloat { 175 }
    private var shelfHeight: CGFloat { 290 }

    private var shelfChunks: [[Article]] {
        let articles = savedArticles.map { $0.toArticle() }
        return stride(from: 0, to: articles.count, by: booksPerShelf).map {
            Array(articles[$0..<min($0 + booksPerShelf, articles.count)])
        }
    }

    private var emptyShelf: some View {
        VStack(spacing: 0) {
            Spacer()

            // Shelf surface
            Rectangle()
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
                .frame(height: 22)

            Rectangle()
                .fill(
                    LinearGradient(
                        colors: [
                            Color(red: 0.60, green: 0.40, blue: 0.25),
                            Color(red: 0.52, green: 0.34, blue: 0.20),
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .frame(height: 8)
                .shadow(color: .black.opacity(0.35), radius: 6, y: 4)

            LinearGradient(
                colors: [.black.opacity(0.15), .clear],
                startPoint: .top,
                endPoint: .bottom
            )
            .frame(height: 10)
        }
    }

    private var emptyLibrary: some View {
        VStack(spacing: 0) {
            Spacer()

            VStack(spacing: 20) {
                Image(systemName: "books.vertical")
                    .font(.system(size: 64))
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

                Text("Your Library is Empty")
                    .font(.system(size: 28, weight: .medium, design: .serif))
                    .foregroundStyle(Color(red: 0.85, green: 0.75, blue: 0.60))

                Text("Search for articles and save them\nto build your collection.")
                    .font(.system(size: 16, design: .serif))
                    .foregroundStyle(Color(red: 0.65, green: 0.55, blue: 0.45))
                    .multilineTextAlignment(.center)
            }

            Spacer()

            // Empty shelves at bottom for atmosphere
            ForEach(0..<3, id: \.self) { _ in
                emptyShelf
                    .frame(height: shelfHeight)
            }
        }
    }
}
