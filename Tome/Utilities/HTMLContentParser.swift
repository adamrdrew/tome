import Foundation

/// Parses Wikipedia parsed HTML into structured ContentBlocks
enum HTMLContentParser {

    private static let skipSections: Set<String> = [
        "references", "notes", "see also", "external links",
        "further reading", "bibliography", "sources", "footnotes",
        "citations", "works cited",
    ]

    private static let minImageWidth = 100

    static func parse(html: String) -> [ContentBlock] {
        var blocks: [ContentBlock] = []
        var skipCurrentSection = false

        // Pre-clean the HTML thoroughly
        var cleaned = html

        // Remove <style> tags and content
        cleaned = removePattern(
            "<style[^>]*>.*?</style>", from: cleaned)

        // Remove reference superscripts
        cleaned = removePattern(
            "<sup[^>]*class=\"reference\"[^>]*>.*?</sup>", from: cleaned)

        // Remove entire pronunciation blocks (nested spans)
        cleaned = removePattern(
            "<span class=\"rt-commentedText[^\"]*\".*?</span>\\s*</span>",
            from: cleaned)
        cleaned = removePattern(
            "<span class=\"IPA[^\"]*\"[^>]*>.*?</span>", from: cleaned)
        cleaned = removePattern(
            "<span class=\"IPA-label[^\"]*\"[^>]*>.*?</span>", from: cleaned)

        // Remove link tags, audio, script
        cleaned = cleaned.replacingOccurrences(
            of: "<link[^>]*/?>", with: "", options: .regularExpression)
        cleaned = removePattern("<audio[^>]*>.*?</audio>", from: cleaned)
        cleaned = removePattern("<script[^>]*>.*?</script>", from: cleaned)

        // Remove hatnotes, short descriptions, infoboxes, navboxes, sidebars
        cleaned = removePattern(
            "<div[^>]*class=\"[^\"]*hatnote[^\"]*\"[^>]*>.*?</div>",
            from: cleaned)
        cleaned = removePattern(
            "<div[^>]*class=\"[^\"]*shortdescription[^\"]*\"[^>]*>.*?</div>",
            from: cleaned)
        cleaned = removePattern(
            "<table[^>]*class=\"[^\"]*infobox[^\"]*\"[^>]*>.*?</table>",
            from: cleaned)

        // Match elements: h2-h4, p, figure
        let pattern =
            "(<h([234])[^>]*>)(.*?)</h\\2>|(<p[^>]*>)(.*?)</p>|(<figure[^>]*>)(.*?)</figure>"

        guard let regex = try? NSRegularExpression(
            pattern: pattern, options: [.dotMatchesLineSeparators]
        ) else { return blocks }

        let nsString = cleaned as NSString
        let matches = regex.matches(
            in: cleaned, range: NSRange(location: 0, length: nsString.length))

        for match in matches {
            // Heading
            if match.range(at: 1).location != NSNotFound {
                let levelStr = nsString.substring(with: match.range(at: 2))
                let level = Int(levelStr) ?? 2
                let innerHTML = nsString.substring(with: match.range(at: 3))
                let text = stripHTML(innerHTML)
                    .trimmingCharacters(in: .whitespacesAndNewlines)
                if !text.isEmpty {
                    if skipSections.contains(text.lowercased()) {
                        skipCurrentSection = true
                        continue
                    }
                    skipCurrentSection = false
                    blocks.append(.heading(level: level, text: text))
                }
                continue
            }

            // Paragraph
            if match.range(at: 4).location != NSNotFound {
                if skipCurrentSection { continue }
                let innerHTML = nsString.substring(with: match.range(at: 5))
                var text = stripHTML(innerHTML)
                    .trimmingCharacters(in: .whitespacesAndNewlines)
                    .replacingOccurrences(
                        of: "\\s+", with: " ", options: .regularExpression)
                // Remove pronunciation remnants
                text = text.replacingOccurrences(
                    of: "\\([^)]*[ˈɪəæɑʃʒŋθð][^)]*\\)",
                    with: "", options: .regularExpression)
                text = text.replacingOccurrences(
                    of: "\\(\\s*\\)", with: "", options: .regularExpression)
                text = text.replacingOccurrences(
                    of: "\\s+", with: " ", options: .regularExpression)
                    .trimmingCharacters(in: .whitespacesAndNewlines)
                if text.count > 5 {
                    blocks.append(.paragraph(text: text))
                }
                continue
            }

            // Figure
            if match.range(at: 6).location != NSNotFound {
                if skipCurrentSection { continue }
                let content = nsString.substring(with: match.range(at: 7))
                if let imageBlock = parseImageFromFigure(content) {
                    blocks.append(imageBlock)
                }
                continue
            }
        }

        return blocks
    }

    // MARK: - Image Parsing

    private static func parseImageFromFigure(_ content: String)
        -> ContentBlock?
    {
        // Try srcset first for higher resolution
        var imageURL: String?

        // Extract srcset - pick the largest variant
        if let srcsetRange = content.range(
            of: "(?<=srcset=\")[^\"]+", options: .regularExpression)
        {
            let srcset = String(content[srcsetRange])
            // Parse srcset entries: "url 1.5x, url 2x"
            let entries = srcset.components(separatedBy: ",")
            var bestURL: String?
            var bestMultiplier: Double = 0
            for entry in entries {
                let parts = entry.trimmingCharacters(in: .whitespaces)
                    .components(separatedBy: " ")
                if parts.count >= 2, let url = parts.first {
                    let mult = parts.last?.replacingOccurrences(
                        of: "x", with: "")
                    let multiplier = Double(mult ?? "1") ?? 1
                    if multiplier > bestMultiplier {
                        bestMultiplier = multiplier
                        bestURL = url
                    }
                }
            }
            if let best = bestURL {
                imageURL = best
            }
        }

        // Fall back to src
        if imageURL == nil {
            if let srcRange = content.range(
                of: "(?<=src=\")[^\"]+", options: .regularExpression)
            {
                imageURL = String(content[srcRange])
            }
        }

        guard var src = imageURL else { return nil }

        // Add protocol
        if src.hasPrefix("//") { src = "https:" + src }

        // Skip SVGs, audio
        let lower = src.lowercased()
        if lower.hasSuffix(".svg") || lower.hasSuffix(".ogg")
            || lower.hasSuffix(".wav") || lower.contains(".svg/")
        {
            return nil
        }

        // Check width
        if let widthRange = content.range(
            of: "(?<=width=\")\\d+", options: .regularExpression)
        {
            if let w = Int(content[widthRange]), w < minImageWidth {
                return nil
            }
        }

        guard let url = URL(string: src) else { return nil }

        // Extract caption
        var caption: String?
        if let start = content.range(of: "<figcaption"),
           let close = content.range(
            of: ">", range: start.upperBound..<content.endIndex),
           let end = content.range(of: "</figcaption>")
        {
            let html = String(content[close.upperBound..<end.lowerBound])
            let text = stripHTML(html)
                .trimmingCharacters(in: .whitespacesAndNewlines)
                .replacingOccurrences(
                    of: "\\s+", with: " ", options: .regularExpression)
            if !text.isEmpty { caption = text }
        }

        return .image(url: url, caption: caption)
    }

    // MARK: - Helpers

    /// Remove a regex pattern using NSRegularExpression (supports dotMatchesLineSeparators)
    private static func removePattern(
        _ pattern: String, from string: String
    ) -> String {
        guard let regex = try? NSRegularExpression(
            pattern: pattern, options: .dotMatchesLineSeparators
        ) else { return string }
        return regex.stringByReplacingMatches(
            in: string,
            range: NSRange(location: 0, length: string.utf16.count),
            withTemplate: ""
        )
    }

    private static func stripHTML(_ html: String) -> String {
        var s = html
        s = s.replacingOccurrences(
            of: "<style[^>]*>.*?</style>", with: "",
            options: .regularExpression)
        s = s.replacingOccurrences(
            of: "<script[^>]*>.*?</script>", with: "",
            options: .regularExpression)
        s = s.replacingOccurrences(
            of: "<br\\s*/?>", with: " ", options: .regularExpression)
        s = s.replacingOccurrences(
            of: "<[^>]+>", with: "", options: .regularExpression)
        s = s.replacingOccurrences(of: "&nbsp;", with: " ")
        s = s.replacingOccurrences(of: "&amp;", with: "&")
        s = s.replacingOccurrences(of: "&lt;", with: "<")
        s = s.replacingOccurrences(of: "&gt;", with: ">")
        s = s.replacingOccurrences(of: "&quot;", with: "\"")
        s = s.replacingOccurrences(of: "&#39;", with: "'")
        s = s.replacingOccurrences(of: "&#8201;", with: "\u{2009}")
        s = s.replacingOccurrences(of: "&#8211;", with: "\u{2013}")
        s = s.replacingOccurrences(of: "&#8212;", with: "\u{2014}")
        s = decodeNumericEntities(s)
        return s
    }

    private static func decodeNumericEntities(_ string: String) -> String {
        var result = string
        while let range = result.range(
            of: "&#\\d+;", options: .regularExpression)
        {
            let entity = String(result[range])
            let digits = entity.dropFirst(2).dropLast()
            if let code = UInt32(digits), let scalar = Unicode.Scalar(code) {
                result.replaceSubrange(range, with: String(scalar))
            } else {
                result.replaceSubrange(range, with: "")
            }
        }
        return result
    }
}
