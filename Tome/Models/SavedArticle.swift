import Foundation
import SwiftData

@Model
class SavedArticle {
    var title: String
    var pageId: Int
    var thumbnailURLString: String?
    var originalImageURLString: String?
    var extract: String
    var fullContent: String?
    @Attribute(.externalStorage) var thumbnailImageData: Data?
    var dateAdded: Date
    var bookmarkPage: Int
    var isFavorite: Bool

    init(
        title: String,
        pageId: Int,
        thumbnailURLString: String? = nil,
        originalImageURLString: String? = nil,
        extract: String,
        fullContent: String? = nil,
        thumbnailImageData: Data? = nil,
        dateAdded: Date = .now,
        bookmarkPage: Int = 0,
        isFavorite: Bool = true
    ) {
        self.title = title
        self.pageId = pageId
        self.thumbnailURLString = thumbnailURLString
        self.originalImageURLString = originalImageURLString
        self.extract = extract
        self.fullContent = fullContent
        self.thumbnailImageData = thumbnailImageData
        self.dateAdded = dateAdded
        self.bookmarkPage = bookmarkPage
        self.isFavorite = isFavorite
    }

    var thumbnailURL: URL? {
        guard let str = thumbnailURLString else { return nil }
        return URL(string: str)
    }

    var originalImageURL: URL? {
        guard let str = originalImageURLString else { return nil }
        return URL(string: str)
    }

    func toArticle() -> Article {
        Article(
            id: pageId,
            title: title,
            extract: extract,
            thumbnailURL: thumbnailURL,
            originalImageURL: originalImageURL,
            cachedThumbnailData: thumbnailImageData
        )
    }
}
