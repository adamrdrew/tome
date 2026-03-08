import Foundation

enum WikipediaService {
    private static let baseURL = "https://en.wikipedia.org"
    private static let apiURL = "\(baseURL)/w/api.php"
    private static let restURL = "\(baseURL)/api/rest_v1"

    private static let session: URLSession = {
        let config = URLSessionConfiguration.default
        config.httpAdditionalHeaders = [
            "User-Agent": "Tome/1.0 (iPad Wikipedia Reader; contact@example.com)"
        ]
        return URLSession(configuration: config)
    }()

    // MARK: - Search

    static func search(query: String) async throws -> [Article] {
        guard !query.trimmingCharacters(in: .whitespaces).isEmpty else { return [] }

        var components = URLComponents(string: apiURL)!
        components.queryItems = [
            URLQueryItem(name: "action", value: "query"),
            URLQueryItem(name: "list", value: "search"),
            URLQueryItem(name: "srsearch", value: query),
            URLQueryItem(name: "srlimit", value: "24"),
            URLQueryItem(name: "format", value: "json"),
        ]

        let (data, _) = try await session.data(from: components.url!)
        let response = try JSONDecoder().decode(WikipediaSearchResponse.self, from: data)

        guard let results = response.query?.search else { return [] }

        // Fetch summaries in parallel for thumbnails
        return await withTaskGroup(of: Article?.self) { group in
            for result in results {
                group.addTask {
                    try? await getSummary(title: result.title)
                }
            }

            var articles: [Article] = []
            for await article in group {
                if let article {
                    articles.append(article)
                }
            }

            // Maintain original search order
            let articleMap = Dictionary(uniqueKeysWithValues: articles.map { ($0.id, $0) })
            return results.compactMap { result in articleMap[result.pageid] }
        }
    }

    // MARK: - Get Summary

    static func getSummary(title: String) async throws -> Article {
        let encodedTitle = title.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? title
        let url = URL(string: "\(restURL)/page/summary/\(encodedTitle)")!

        let (data, _) = try await session.data(from: url)
        let summary = try JSONDecoder().decode(WikipediaSummaryResponse.self, from: data)

        return Article(
            id: summary.pageid,
            title: summary.title,
            extract: summary.extract,
            thumbnailURL: summary.thumbnail.flatMap { URL(string: $0.source) },
            originalImageURL: summary.originalimage.flatMap { URL(string: $0.source) }
        )
    }

    // MARK: - Get Full Content

    static func getFullContent(title: String) async throws -> String {
        var components = URLComponents(string: apiURL)!
        components.queryItems = [
            URLQueryItem(name: "action", value: "query"),
            URLQueryItem(name: "prop", value: "extracts"),
            URLQueryItem(name: "explaintext", value: "true"),
            URLQueryItem(name: "titles", value: title),
            URLQueryItem(name: "format", value: "json"),
        ]

        let (data, _) = try await session.data(from: components.url!)
        let response = try JSONDecoder().decode(WikipediaExtractResponse.self, from: data)

        guard let pages = response.query?.pages,
              let page = pages.values.first,
              let extract = page.extract
        else {
            throw WikipediaError.contentNotFound
        }

        return extract
    }
}

enum WikipediaError: Error, LocalizedError {
    case contentNotFound
    case networkError(Error)

    var errorDescription: String? {
        switch self {
        case .contentNotFound: "Article content not found"
        case .networkError(let error): "Network error: \(error.localizedDescription)"
        }
    }
}
