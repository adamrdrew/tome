import UIKit

/// Converts ContentBlocks into ReaderPages with proper typography.
enum ContentBlockFormatter {

    static func format(
        blocks: [ContentBlock],
        bodyFont: UIFont,
        lineSpacing: CGFloat,
        textColor: UIColor,
        headingColor: UIColor,
        pageSize: CGSize
    ) -> [ReaderPage] {
        let bodySize = bodyFont.pointSize
        let h2Font = boldFont(from: bodyFont, size: bodySize * 1.4)
        let h3Font = boldFont(from: bodyFont, size: bodySize * 1.15)
        let h4Font = boldFont(from: bodyFont, size: bodySize * 1.05)

        // Pre-process: move headings that appear before images to after them,
        // so headings flow with text instead of sitting alone before an image page.
        // Handles consecutive headings (h2, h3, ...) and consecutive images.
        var reordered: [ContentBlock] = []
        var i = 0
        while i < blocks.count {
            // Collect a run of consecutive headings
            var headings: [ContentBlock] = []
            while i < blocks.count, case .heading = blocks[i] {
                headings.append(blocks[i])
                i += 1
            }

            // If headings are followed by image(s), emit images first then headings
            if !headings.isEmpty, i < blocks.count, blocks[i].isImage {
                while i < blocks.count, blocks[i].isImage {
                    reordered.append(blocks[i])
                    i += 1
                }
                reordered.append(contentsOf: headings)
            } else {
                // No image follows — emit headings as-is
                reordered.append(contentsOf: headings)
                if i < blocks.count {
                    reordered.append(blocks[i])
                    i += 1
                }
            }
        }

        var result: [ReaderPage] = []
        var currentText = NSMutableAttributedString()
        var elementCount = 0

        func flushText() {
            guard currentText.length > 0 else { return }
            let pages = TextPaginator.paginate(
                attributedText: currentText, pageSize: pageSize)
            result.append(contentsOf: pages.map { .text($0) })
            currentText = NSMutableAttributedString()
            elementCount = 0
        }

        for block in reordered {
            switch block {
            case .heading(let level, let text):
                // H2 = major section: always start on a fresh page
                if level == 2 {
                    flushText()
                }

                let font: UIFont
                var spacingBefore: CGFloat
                switch level {
                case 2:
                    font = h2Font
                    spacingBefore = bodySize * 2.5
                case 3:
                    font = h3Font
                    spacingBefore = bodySize * 2.0
                default:
                    font = h4Font
                    spacingBefore = bodySize * 1.8
                }

                if elementCount == 0 { spacingBefore = 0 }

                let style = NSMutableParagraphStyle()
                style.paragraphSpacingBefore = spacingBefore
                style.paragraphSpacing = bodySize * 0.5
                style.lineSpacing = lineSpacing * 0.5

                if elementCount > 0 {
                    currentText.append(NSAttributedString(string: "\n"))
                }
                currentText.append(
                    NSAttributedString(string: text, attributes: [
                        .font: font,
                        .foregroundColor: headingColor,
                        .paragraphStyle: style,
                    ]))
                elementCount += 1

            case .paragraph(let text):
                let style = NSMutableParagraphStyle()
                style.lineSpacing = lineSpacing
                style.paragraphSpacingBefore =
                    elementCount == 0 ? 0 : bodySize * 0.8
                style.paragraphSpacing = 0

                if elementCount > 0 {
                    currentText.append(NSAttributedString(string: "\n"))
                }
                currentText.append(
                    NSAttributedString(string: text, attributes: [
                        .font: bodyFont,
                        .foregroundColor: textColor,
                        .paragraphStyle: style,
                        .kern: 0.3 as NSNumber,
                    ]))
                elementCount += 1

            case .image(let url, let caption):
                flushText()
                result.append(.image(url: url, caption: caption))
            }
        }

        flushText()
        return result
    }

    private static func boldFont(from font: UIFont, size: CGFloat) -> UIFont {
        let base =
            UIFont(name: font.fontName, size: size) ?? .systemFont(ofSize: size)
        if let descriptor = base.fontDescriptor.withSymbolicTraits(.traitBold) {
            return UIFont(descriptor: descriptor, size: 0)
        }
        return base
    }
}
