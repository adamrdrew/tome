import Foundation

/// A parsed block of article content
enum ContentBlock: Sendable {
    case heading(level: Int, text: String)
    case paragraph(text: String)
    case image(url: URL, caption: String?)

    var isImage: Bool {
        if case .image = self { return true }
        return false
    }
}

/// A page ready for display in the reader
enum ReaderPage: @unchecked Sendable {
    case text(NSAttributedString)
    case image(url: URL, caption: String?)
}
