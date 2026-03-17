import Foundation

struct OpenArticle: Identifiable {
    let id = UUID()
    let article: Article
    let content: String
    var currentPage: Int = 0
    var totalPages: Int = 1
}
