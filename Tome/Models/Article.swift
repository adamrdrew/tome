import Foundation

struct Article: Identifiable, Hashable, Sendable {
    let id: Int
    let title: String
    let extract: String
    let thumbnailURL: URL?
    let originalImageURL: URL?
    let cachedThumbnailData: Data?

    var displayTitle: String {
        title.replacingOccurrences(of: "_", with: " ")
    }

    var coverGradientColors: (primary: UInt, secondary: UInt) {
        let hash = abs(title.hashValue)
        let palettes: [(UInt, UInt)] = [
            (0x8B1A1A, 0x4A0E0E), // Deep burgundy
            (0x1B4332, 0x0B2218), // Forest green
            (0x1B3A5C, 0x0D1F33), // Navy blue
            (0x4A1A6B, 0x2D0E42), // Rich purple
            (0x8B4513, 0x4A2508), // Burnt sienna
            (0x1A5C5C, 0x0E3333), // Teal
            (0x5C3A1A, 0x33200E), // Walnut
            (0x6B1A4A, 0x420E2D), // Plum
            (0x3A5C1A, 0x20330E), // Olive
            (0x5C1A1A, 0x330E0E), // Crimson
        ]
        return palettes[hash % palettes.count]
    }
}

// MARK: - API Response Types

struct WikipediaSearchResponse: Codable, Sendable {
    let query: SearchQuery?

    struct SearchQuery: Codable, Sendable {
        let search: [SearchResult]
    }

    struct SearchResult: Codable, Sendable {
        let pageid: Int
        let title: String
        let snippet: String
    }
}

struct WikipediaSummaryResponse: Codable, Sendable {
    let title: String
    let pageid: Int
    let extract: String
    let thumbnail: ImageInfo?
    let originalimage: ImageInfo?

    struct ImageInfo: Codable, Sendable {
        let source: String
    }
}

struct WikipediaParseResponse: Codable, Sendable {
    let parse: ParseResult?

    struct ParseResult: Codable, Sendable {
        let title: String?
        let pageid: Int?
        let text: TextContent?

        struct TextContent: Codable, Sendable {
            let content: String

            enum CodingKeys: String, CodingKey {
                case content = "*"
            }
        }
    }
}

struct WikipediaExtractResponse: Codable, Sendable {
    let query: ExtractQuery?

    struct ExtractQuery: Codable, Sendable {
        let pages: [String: PageContent]
    }

    struct PageContent: Codable, Sendable {
        let pageid: Int?
        let title: String?
        let extract: String?
    }
}
