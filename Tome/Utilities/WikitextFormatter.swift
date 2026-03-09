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

        for block in blocks {
            switch block {
            case .heading(let level, let text):
                // H2 = major section: start on a fresh page
                if level == 2 {
                    flushText()
                }

                let font: UIFont
                var spacingBefore: CGFloat = 0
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

                let style = NSMutableParagraphStyle()
                style.lineSpacing = lineSpacing * 0.5
                style.paragraphSpacingBefore =
                    elementCount == 0 ? 0 : spacingBefore
                style.paragraphSpacing = bodySize * 0.6

                let attrs: [NSAttributedString.Key: Any] = [
                    .font: font,
                    .foregroundColor: headingColor,
                    .paragraphStyle: style,
                ]

                // Use \n with the SAME attributes as the heading
                // so the paragraph break is clean
                if elementCount > 0 {
                    currentText.append(
                        NSAttributedString(string: "\n", attributes: attrs))
                }
                currentText.append(
                    NSAttributedString(string: text, attributes: attrs))
                elementCount += 1

            case .paragraph(let text):
                let style = NSMutableParagraphStyle()
                style.lineSpacing = lineSpacing
                style.paragraphSpacingBefore =
                    elementCount == 0 ? 0 : bodySize * 0.9
                style.paragraphSpacing = bodySize * 0.1

                let attrs: [NSAttributedString.Key: Any] = [
                    .font: bodyFont,
                    .foregroundColor: textColor,
                    .paragraphStyle: style,
                    .kern: 0.3 as NSNumber,
                ]

                if elementCount > 0 {
                    currentText.append(
                        NSAttributedString(string: "\n", attributes: attrs))
                }
                currentText.append(
                    NSAttributedString(string: text, attributes: attrs))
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
