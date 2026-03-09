import UIKit

nonisolated enum TextPaginator {
    static func paginate(
        text: String,
        pageSize: CGSize,
        font: UIFont,
        lineSpacing: CGFloat,
        margins: UIEdgeInsets = UIEdgeInsets(top: 90, left: 90, bottom: 90, right: 90)
    ) -> [String] {
        let textAreaWidth = pageSize.width - margins.left - margins.right
        let textAreaHeight = pageSize.height - margins.top - margins.bottom

        guard textAreaWidth > 0, textAreaHeight > 0, !text.isEmpty else {
            return [text]
        }

        let paragraphStyle = NSMutableParagraphStyle()
        paragraphStyle.lineSpacing = lineSpacing
        paragraphStyle.paragraphSpacing = lineSpacing * 0.8
        paragraphStyle.lineBreakMode = .byWordWrapping

        let attributes: [NSAttributedString.Key: Any] = [
            .font: font,
            .paragraphStyle: paragraphStyle,
        ]

        let attributedString = NSAttributedString(string: text, attributes: attributes)

        // Use TextKit 1 for reliable pagination
        let textStorage = NSTextStorage(attributedString: attributedString)
        let layoutManager = NSLayoutManager()
        textStorage.addLayoutManager(layoutManager)

        var pages: [String] = []
        var currentLocation = 0
        let textLength = attributedString.length

        while currentLocation < textLength {
            let textContainer = NSTextContainer(size: CGSize(width: textAreaWidth, height: textAreaHeight))
            textContainer.lineFragmentPadding = 0
            layoutManager.addTextContainer(textContainer)

            let glyphRange = layoutManager.glyphRange(for: textContainer)
            let charRange = layoutManager.characterRange(forGlyphRange: glyphRange, actualGlyphRange: nil)

            if charRange.length == 0 { break }

            let pageText = (text as NSString).substring(with: charRange)
                .trimmingCharacters(in: .whitespacesAndNewlines)

            if !pageText.isEmpty {
                pages.append(pageText)
            }

            currentLocation = charRange.location + charRange.length
        }

        return pages.isEmpty ? [text] : pages
    }

    static func paginate(
        attributedText: NSAttributedString,
        pageSize: CGSize,
        margins: UIEdgeInsets = UIEdgeInsets(top: 90, left: 90, bottom: 90, right: 90)
    ) -> [NSAttributedString] {
        let textAreaWidth = pageSize.width - margins.left - margins.right
        let textAreaHeight = pageSize.height - margins.top - margins.bottom

        guard textAreaWidth > 0, textAreaHeight > 0, attributedText.length > 0 else {
            return [attributedText]
        }

        let textStorage = NSTextStorage(attributedString: attributedText)
        let layoutManager = NSLayoutManager()
        textStorage.addLayoutManager(layoutManager)

        var pages: [NSAttributedString] = []
        var currentLocation = 0
        let textLength = attributedText.length

        while currentLocation < textLength {
            let textContainer = NSTextContainer(
                size: CGSize(width: textAreaWidth, height: textAreaHeight)
            )
            textContainer.lineFragmentPadding = 0
            layoutManager.addTextContainer(textContainer)

            let glyphRange = layoutManager.glyphRange(for: textContainer)
            let charRange = layoutManager.characterRange(
                forGlyphRange: glyphRange, actualGlyphRange: nil
            )

            if charRange.length == 0 { break }

            let pageAttrStr = attributedText.attributedSubstring(from: charRange)
            pages.append(pageAttrStr)

            currentLocation = charRange.location + charRange.length
        }

        return pages.isEmpty ? [attributedText] : pages
    }

    static func parseSections(from text: String) -> [(title: String?, content: String)] {
        let lines = text.components(separatedBy: "\n")
        var sections: [(title: String?, content: String)] = []
        var currentTitle: String? = nil
        var currentContent: [String] = []

        for line in lines {
            let trimmed = line.trimmingCharacters(in: .whitespaces)

            if trimmed.hasPrefix("==") && trimmed.hasSuffix("==") {
                let content = currentContent.joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
                if !content.isEmpty || currentTitle != nil {
                    sections.append((title: currentTitle, content: content))
                }

                currentTitle = trimmed
                    .trimmingCharacters(in: CharacterSet(charactersIn: "="))
                    .trimmingCharacters(in: .whitespaces)
                currentContent = []
            } else {
                currentContent.append(line)
            }
        }

        let content = currentContent.joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
        if !content.isEmpty {
            sections.append((title: currentTitle, content: content))
        }

        return sections
    }
}
