import SwiftUI
import WebKit

struct ArticleWebView: UIViewControllerRepresentable {
    let title: String
    let htmlContent: String
    let fontSize: Double
    let fontFamily: String
    let lineSpacing: Double
    let themeBg: String
    let themeText: String
    let themeSecondary: String
    @Binding var currentPage: Int
    @Binding var totalPages: Int
    let onCenterTapped: () -> Void
    var onLinkTapped: ((String) -> Void)?

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    func makeUIViewController(context: Context) -> UIViewController {
        let coord = context.coordinator
        let container = UIViewController()

        // Hidden WKWebView for rendering + snapshotting
        let webView = coord.createWebView()
        container.view.addSubview(webView)
        webView.frame = container.view.bounds
        webView.autoresizingMask = [.flexibleWidth, .flexibleHeight]

        // UIPageViewController with native page curl
        let pvc = UIPageViewController(
            transitionStyle: .pageCurl,
            navigationOrientation: .horizontal,
            options: [.spineLocation: UIPageViewController.SpineLocation.min.rawValue]
        )
        pvc.dataSource = coord
        pvc.delegate = coord
        pvc.isDoubleSided = false

        container.addChild(pvc)
        container.view.addSubview(pvc.view)
        pvc.view.frame = container.view.bounds
        pvc.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        pvc.didMove(toParent: container)
        coord.pageViewController = pvc

        // Center tap gesture — fails outside center region so UIPageViewController
        // can handle left/right taps for page turning without interference
        let tap = CenterRegionTapGesture(target: coord, action: #selector(Coordinator.handleTap(_:)))
        tap.delegate = coord
        pvc.view.addGestureRecognizer(tap)

        // Make UIPageViewController's built-in gestures defer to center tap
        for gesture in pvc.gestureRecognizers ?? [] {
            gesture.require(toFail: tap)
        }

        // Show placeholder while loading
        let placeholder = SnapshotPageController()
        placeholder.pageIndex = 0
        placeholder.view.backgroundColor = coord.themeBackgroundColor()
        pvc.setViewControllers([placeholder], direction: .forward, animated: false)

        // Load HTML
        let html = buildHTMLDocument()
        webView.loadHTMLString(html, baseURL: URL(string: "https://en.wikipedia.org"))

        return container
    }

    func updateUIViewController(_ vc: UIViewController, context: Context) {
        let coord = context.coordinator
        coord.parent = self

        let snap = SettingsSnapshot(
            fontSize: fontSize, fontFamily: fontFamily,
            lineSpacing: lineSpacing, themeBg: themeBg,
            themeText: themeText, themeSecondary: themeSecondary
        )

        if coord.lastSettings != snap {
            coord.lastSettings = snap
            coord.snapshotCache.removeAll()
            coord.snapshotQueue.removeAll()
            let js = """
                applySettings(\(fontSize), '\(fontFamily)', \(lineSpacing),
                    '\(themeBg)', '\(themeText)', '\(themeSecondary)');
            """
            coord.webView?.evaluateJavaScript(js)
        }

        if coord.lastExternalPage != currentPage && coord.isReady {
            coord.lastExternalPage = currentPage
            coord.navigateToPage(currentPage)
        }
    }

    // MARK: - Settings Snapshot

    struct SettingsSnapshot: Equatable {
        let fontSize: Double
        let fontFamily: String
        let lineSpacing: Double
        let themeBg: String
        let themeText: String
        let themeSecondary: String
    }

    // MARK: - Coordinator

    class Coordinator: NSObject, UIPageViewControllerDataSource, UIPageViewControllerDelegate,
                       WKNavigationDelegate, WKScriptMessageHandler, UIGestureRecognizerDelegate {
        var parent: ArticleWebView
        var webView: WKWebView?
        var pageViewController: UIPageViewController?
        var snapshotCache: [Int: UIImage] = [:]
        var lastSettings: SettingsSnapshot?
        var lastExternalPage: Int = 0
        var pageCount: Int = 1
        var isReady = false

        // Serial snapshot queue
        var snapshotQueue: [(page: Int, callback: (UIImage?) -> Void)] = []
        private var isSnapshotting = false
        private var snapshotReadyCallback: (() -> Void)?

        init(_ parent: ArticleWebView) {
            self.parent = parent
        }

        func createWebView() -> WKWebView {
            let config = WKWebViewConfiguration()
            let uc = WKUserContentController()
            uc.add(WeakScriptMessageHandler(self), name: "bridge")
            config.userContentController = uc

            let wv = WKWebView(frame: .zero, configuration: config)
            wv.navigationDelegate = self
            wv.scrollView.isScrollEnabled = false
            wv.scrollView.bounces = false
            wv.isOpaque = false
            wv.backgroundColor = .clear
            wv.scrollView.backgroundColor = .clear
            wv.allowsLinkPreview = false
            self.webView = wv
            return wv
        }

        func themeBackgroundColor() -> UIColor {
            parseRGBColor(parent.themeBg)
        }

        // MARK: - Tap Handling

        @objc func handleTap(_ gesture: UITapGestureRecognizer) {
            guard let view = gesture.view else { return }
            let location = gesture.location(in: view)

            guard let webView = webView, isReady else {
                parent.onCenterTapped()
                return
            }

            let currentVisiblePage = (pageViewController?.viewControllers?.first as? SnapshotPageController)?.pageIndex ?? 0
            let x = location.x
            let y = location.y

            // Use proximity-based link search instead of single-pixel elementFromPoint.
            // Snapshot images may drift slightly from live WKWebView layout (async image
            // loading causes reflow), and finger taps cover ~44pt but elementFromPoint
            // checks a single pixel. Search all visible links for the closest one.
            let js = """
                goToPage(\(currentVisiblePage));
                (function() {
                    var tapX = \(x), tapY = \(y);
                    var pad = 24;
                    var vw = window.innerWidth;
                    var best = null, bestDist = 1e9;
                    var links = document.querySelectorAll('a[href]');
                    for (var i = 0; i < links.length; i++) {
                        var rects = links[i].getClientRects();
                        for (var j = 0; j < rects.length; j++) {
                            var r = rects[j];
                            if (r.width === 0 || r.height === 0) continue;
                            if (r.right < 0 || r.left > vw) continue;
                            var cx = Math.max(r.left, Math.min(tapX, r.right));
                            var cy = Math.max(r.top, Math.min(tapY, r.bottom));
                            var dist = Math.sqrt((tapX - cx) * (tapX - cx) + (tapY - cy) * (tapY - cy));
                            if (dist < pad && dist < bestDist) {
                                bestDist = dist;
                                best = links[i].href;
                            }
                        }
                    }
                    return best;
                })();
            """
            webView.evaluateJavaScript(js) { [weak self] result, _ in
                guard let self = self else { return }
                if let href = result as? String, let title = self.extractWikiTitle(from: href) {
                    self.parent.onLinkTapped?(title)
                } else {
                    self.parent.onCenterTapped()
                }
            }
        }

        func extractWikiTitle(from href: String) -> String? {
            guard let url = URL(string: href),
                  url.pathComponents.count >= 3,
                  url.pathComponents[1] == "wiki" else { return nil }
            let title = url.pathComponents[2]
            let skipPrefixes = ["Special:", "Help:", "File:", "Category:",
                                "Template:", "Wikipedia:", "Talk:", "User:", "Portal:"]
            for prefix in skipPrefixes {
                if title.hasPrefix(prefix) { return nil }
            }
            return title
        }

        func gestureRecognizer(
            _ gestureRecognizer: UIGestureRecognizer,
            shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer
        ) -> Bool {
            true
        }

        func gestureRecognizer(
            _ gestureRecognizer: UIGestureRecognizer,
            shouldRequireFailureOf other: UIGestureRecognizer
        ) -> Bool {
            false
        }

        func gestureRecognizer(
            _ gestureRecognizer: UIGestureRecognizer,
            shouldBeRequiredToFailBy other: UIGestureRecognizer
        ) -> Bool {
            other is UITapGestureRecognizer && !(other is CenterRegionTapGesture)
        }

        // MARK: - Snapshotting

        func snapshotPage(_ page: Int, completion: @escaping (UIImage?) -> Void) {
            if let cached = snapshotCache[page] {
                completion(cached)
                return
            }

            snapshotQueue.append((page, completion))
            processNextSnapshot()
        }

        private func processNextSnapshot() {
            guard !isSnapshotting, !snapshotQueue.isEmpty else { return }
            let next = snapshotQueue.removeFirst()

            if let cached = snapshotCache[next.page] {
                next.callback(cached)
                processNextSnapshot()
                return
            }

            guard let webView = webView, isReady else {
                next.callback(nil)
                processNextSnapshot()
                return
            }

            isSnapshotting = true

            webView.evaluateJavaScript("goToPageImmediate(\(next.page));") { [weak self] _, _ in
                guard let self = self else { return }
                self.snapshotReadyCallback = { [weak self] in
                    guard let self = self, let webView = self.webView else { return }
                    webView.takeSnapshot(with: nil) { [weak self] image, _ in
                        guard let self = self else { return }
                        if let image {
                            self.snapshotCache[next.page] = image
                        }
                        next.callback(image)
                        self.isSnapshotting = false
                        self.processNextSnapshot()
                    }
                }
            }
        }

        func precachePages(around page: Int) {
            let lo = max(0, page - 3)
            let hi = min(pageCount - 1, page + 3)
            guard lo <= hi else { return }

            // Evict far pages
            for key in snapshotCache.keys where key < lo - 1 || key > hi + 1 {
                snapshotCache.removeValue(forKey: key)
            }

            // Cache nearby
            for p in lo...hi where snapshotCache[p] == nil {
                snapshotPage(p) { _ in }
            }
        }

        // MARK: - Navigation

        func navigateToPage(_ page: Int) {
            guard let pvc = pageViewController, isReady else { return }
            let target = max(0, min(page, pageCount - 1))
            guard let current = pvc.viewControllers?.first as? SnapshotPageController,
                  current.pageIndex != target else { return }

            // Clear pending snapshots when jumping
            snapshotQueue.removeAll()

            let direction: UIPageViewController.NavigationDirection =
                target > current.pageIndex ? .forward : .reverse

            let vc = makePageVC(for: target)
            pvc.setViewControllers([vc], direction: direction, animated: true)
            precachePages(around: target)
        }

        // MARK: - Page VC Factory

        func makePageVC(for index: Int) -> SnapshotPageController {
            let vc = SnapshotPageController()
            vc.pageIndex = index
            vc.view.backgroundColor = themeBackgroundColor()

            if let cached = snapshotCache[index] {
                vc.setSnapshot(cached)
            } else {
                snapshotPage(index) { [weak vc] image in
                    vc?.setSnapshot(image)
                }
            }

            return vc
        }

        func parseRGBColor(_ rgb: String) -> UIColor {
            let nums = rgb
                .replacingOccurrences(of: "rgb(", with: "")
                .replacingOccurrences(of: ")", with: "")
                .split(separator: ",")
                .compactMap { Double($0.trimmingCharacters(in: .whitespaces)) }
            guard nums.count == 3 else { return .systemBackground }
            return UIColor(red: nums[0] / 255, green: nums[1] / 255, blue: nums[2] / 255, alpha: 1)
        }

        // MARK: - WKNavigationDelegate

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            // Only recalculate — do NOT call goToPageImmediate here.
            // goToPageImmediate sends a snapshotReady message that arrives async
            // and gets consumed by the snapshot queue, causing page 0's snapshot
            // to capture the wrong page content (poisoning the entire index chain).
            // The pageInfo handler will navigate to the correct page instead.
            webView.evaluateJavaScript("recalculate();")
        }

        func webView(
            _ wv: WKWebView,
            decidePolicyFor navigationAction: WKNavigationAction
        ) async -> WKNavigationActionPolicy {
            navigationAction.navigationType == .linkActivated ? .cancel : .allow
        }

        // MARK: - WKScriptMessageHandler

        func userContentController(
            _ uc: WKUserContentController,
            didReceive message: WKScriptMessage
        ) {
            guard let dict = message.body as? [String: Any],
                  let action = dict["action"] as? String else { return }

            switch action {
            case "pageInfo":
                if let total = dict["totalPages"] as? Int,
                   let current = dict["currentPage"] as? Int {
                    let wasReady = isReady
                    pageCount = max(1, total)
                    parent.totalPages = pageCount
                    isReady = true

                    if !wasReady || snapshotCache.isEmpty {
                        // Determine the correct target page:
                        // - First load: respect parent.currentPage (may include bookmark)
                        // - Settings change: maintain user's current position (lastExternalPage)
                        // Do NOT blindly use JS `current` — it's 0 on first load and
                        // may be stale (set by snapshot pre-caching) on settings changes.
                        let targetPage: Int
                        if !wasReady {
                            targetPage = max(0, min(parent.currentPage, pageCount - 1))
                        } else {
                            targetPage = max(0, min(lastExternalPage, pageCount - 1))
                        }

                        lastExternalPage = targetPage
                        parent.currentPage = targetPage

                        snapshotPage(targetPage) { [weak self] _ in
                            guard let self = self, let pvc = self.pageViewController else { return }
                            let vc = self.makePageVC(for: targetPage)
                            pvc.setViewControllers([vc], direction: .forward, animated: false)
                            self.precachePages(around: targetPage)
                        }
                    }
                }
            case "snapshotReady":
                snapshotReadyCallback?()
                snapshotReadyCallback = nil
            default:
                break
            }
        }

        // MARK: - UIPageViewControllerDataSource

        func pageViewController(
            _ pvc: UIPageViewController,
            viewControllerBefore vc: UIViewController
        ) -> UIViewController? {
            guard let page = (vc as? SnapshotPageController)?.pageIndex,
                  page > 0 else { return nil }
            return makePageVC(for: page - 1)
        }

        func pageViewController(
            _ pvc: UIPageViewController,
            viewControllerAfter vc: UIViewController
        ) -> UIViewController? {
            guard let page = (vc as? SnapshotPageController)?.pageIndex,
                  page < pageCount - 1 else { return nil }
            return makePageVC(for: page + 1)
        }

        // MARK: - UIPageViewControllerDelegate

        func pageViewController(
            _ pvc: UIPageViewController,
            didFinishAnimating finished: Bool,
            previousViewControllers: [UIViewController],
            transitionCompleted completed: Bool
        ) {
            guard completed,
                  let page = (pvc.viewControllers?.first as? SnapshotPageController)?.pageIndex
            else { return }
            lastExternalPage = page
            parent.currentPage = page
            precachePages(around: page)
        }
    }

    // MARK: - HTML Document

    private func buildHTMLDocument() -> String {
        let cleaned = Self.cleanWikipediaHTML(htmlContent)
        let displayTitle = title
            .replacingOccurrences(of: "_", with: " ")
            .replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")

        return """
        <!DOCTYPE html>
        <html>
        <head>
        <meta charset="utf-8">
        <meta name="viewport" content="width=device-width,initial-scale=1,maximum-scale=1,user-scalable=no">
        <style>\(Self.cssStyles)</style>
        </head>
        <body style="
            --bg-color:\(themeBg);
            --text-color:\(themeText);
            --secondary-color:\(themeSecondary);
            --font-family:\(fontFamily);
            --font-size:\(fontSize)px;
            --line-height:\(1.5 + lineSpacing * 0.04);
        ">
        <div id="wrapper">
        <div id="content">
            <div class="title-page">
                <div class="ornament"><span class="line"></span><span class="sym">&#10087;</span><span class="line"></span></div>
                <h1 class="article-title">\(displayTitle)</h1>
                <div class="ornament"><span class="line"></span><span class="sym">&bull;</span><span class="line"></span></div>
                <p class="subtitle">From Wikipedia, the free encyclopedia</p>
            </div>
            \(cleaned)
        </div>
        </div>
        <script>\(Self.jsCode)</script>
        </body>
        </html>
        """
    }

    // MARK: - HTML Cleaning

    static func cleanWikipediaHTML(_ html: String) -> String {
        var h = html
        let removePatterns = [
            // Edit section links
            "<span class=\"mw-editsection\">.*?</span></span>",
            // Hatnotes and short descriptions
            "<div[^>]*class=\"[^\"]*hatnote[^\"]*\"[^>]*>.*?</div>",
            "<div[^>]*class=\"[^\"]*shortdescription[^\"]*\"[^>]*>.*?</div>",
            // Portal bars (remove entire structure)
            "<div[^>]*class=\"[^\"]*portal-bar[^\"]*\"[^>]*>[\\s\\S]*?</div>\\s*</div>",
            // Audio elements
            "<audio[^>]*>.*?</audio>",
            // Script and style
            "<script[^>]*>.*?</script>",
            "<style[^>]*>.*?</style>",
            // Link tags
            "<link[^>]*/?>",
        ]

        for pattern in removePatterns {
            if let regex = try? NSRegularExpression(
                pattern: pattern, options: .dotMatchesLineSeparators
            ) {
                h = regex.stringByReplacingMatches(
                    in: h,
                    range: NSRange(location: 0, length: h.utf16.count),
                    withTemplate: ""
                )
            }
        }
        return h
    }

    // MARK: - CSS

    static let cssStyles = """
    * {
        box-sizing: border-box;
        -webkit-text-size-adjust: none;
    }

    html, body {
        margin: 0;
        padding: 0;
        overflow: hidden;
        height: 100%;
        width: 100%;
        background: var(--bg-color);
        color: var(--text-color);
        font-family: var(--font-family);
        font-size: var(--font-size);
        line-height: var(--line-height);
        -webkit-font-smoothing: antialiased;
    }

    #wrapper {
        overflow: hidden;
        width: 100vw;
        height: 100vh;
    }

    #content {
        column-fill: auto;
        overflow: visible;
    }

    /* Title page */
    .title-page {
        break-after: column;
        display: flex;
        flex-direction: column;
        justify-content: center;
        align-items: center;
        text-align: center;
        height: 100%;
        padding: 40px;
    }

    .title-page .article-title {
        font-size: 2.2em;
        font-weight: bold;
        margin: 24px 40px;
        color: var(--text-color);
        line-height: 1.2;
        border: none;
        padding: 0;
    }

    .title-page .subtitle {
        font-size: 0.85em;
        color: var(--secondary-color);
        font-style: italic;
        margin-top: 16px;
    }

    .ornament {
        display: flex;
        align-items: center;
        gap: 12px;
    }

    .ornament .line {
        display: inline-block;
        width: 60px;
        height: 0.5px;
        background: var(--secondary-color);
        opacity: 0.5;
    }

    .ornament .sym {
        color: var(--secondary-color);
        font-size: 1.2em;
    }

    /* Headings */
    h1, h2 {
        font-size: 1.4em;
        margin: 1.8em 0 0.5em 0;
        color: var(--text-color);
        border-bottom: 1px solid var(--secondary-color);
        padding-bottom: 0.3em;
    }

    h3 {
        font-size: 1.15em;
        margin: 1.4em 0 0.4em 0;
        color: var(--text-color);
    }

    h4, h5, h6 {
        font-size: 1.05em;
        margin: 1.2em 0 0.3em 0;
        color: var(--text-color);
    }

    /* Paragraphs */
    p {
        margin: 0.6em 0;
        text-align: justify;
        hyphens: auto;
        -webkit-hyphens: auto;
    }

    /* Links */
    a {
        color: var(--text-color);
        text-decoration: underline;
        text-decoration-color: var(--secondary-color);
        text-underline-offset: 2px;
        text-decoration-thickness: 0.5px;
    }

    /* Lists */
    ul, ol {
        margin: 0.5em 0;
        padding-left: 1.5em;
    }

    li { margin: 0.3em 0; }

    dl { margin: 0.5em 0; }
    dt { font-weight: bold; margin-top: 0.5em; }
    dd { margin-left: 1.5em; margin-bottom: 0.3em; }

    /* Tables */
    table {
        border-collapse: collapse;
        margin: 1em 0;
        font-size: 0.85em;
        width: auto;
        max-width: 100%;
        overflow-wrap: break-word;
    }

    .wikitable, table.wikitable {
        border: 1px solid var(--secondary-color);
    }

    .wikitable th, table.wikitable th {
        background: color-mix(in srgb, var(--bg-color) 85%, var(--text-color) 15%);
        padding: 8px 12px;
        border: 1px solid var(--secondary-color);
        font-weight: bold;
        text-align: left;
    }

    .wikitable td, table.wikitable td {
        padding: 6px 12px;
        border: 1px solid color-mix(in srgb, var(--secondary-color) 50%, transparent);
        vertical-align: top;
    }

    .wikitable tr:nth-child(even), table.wikitable tr:nth-child(even) {
        background: color-mix(in srgb, var(--bg-color) 95%, var(--text-color) 5%);
    }

    /* Infobox */
    .infobox, table.infobox {
        float: none !important;
        width: 100% !important;
        margin: 1em 0;
        border: 1px solid var(--secondary-color);
        font-size: 0.85em;
    }

    .infobox th, table.infobox th {
        background: color-mix(in srgb, var(--bg-color) 85%, var(--text-color) 15%);
        padding: 6px 10px;
        text-align: left;
    }

    .infobox td, table.infobox td {
        padding: 6px 10px;
    }

    /* Blockquotes */
    blockquote {
        margin: 1em 0;
        padding: 0.5em 1.5em;
        border-left: 3px solid var(--secondary-color);
        color: var(--secondary-color);
        font-style: italic;
    }

    /* Code */
    pre, code {
        font-family: Menlo, 'Courier New', monospace;
        font-size: 0.85em;
        background: color-mix(in srgb, var(--bg-color) 90%, var(--text-color) 10%);
        border-radius: 3px;
    }

    code { padding: 0.1em 0.3em; }

    pre {
        padding: 1em;
        overflow-x: auto;
        margin: 0.8em 0;
        white-space: pre-wrap;
    }

    /* Math */
    math { font-size: 1em; }

    .mwe-math-element {
        margin: 0.3em 0;
        overflow-x: auto;
    }

    .mwe-math-element img {
        vertical-align: middle;
        filter: var(--math-filter, none);
    }

    .mwe-math-fallback-image-inline,
    .mwe-math-fallback-image-display {
        vertical-align: middle;
    }

    /* Figures / Images */
    figure, .thumb, .tmulti {
        margin: 1em auto;
        text-align: center;
        max-width: 100%;
        float: none !important;
    }

    figure img, .thumb img, .tmulti img {
        max-width: 100%;
        height: auto;
        border-radius: 2px;
    }

    figcaption, .thumbcaption {
        font-size: 0.8em;
        color: var(--secondary-color);
        font-style: italic;
        margin-top: 6px;
        text-align: center;
    }

    /* Gallery */
    .gallery {
        display: flex;
        flex-wrap: wrap;
        gap: 8px;
        justify-content: center;
        margin: 1em 0;
    }

    .gallerybox { flex: 0 0 auto; }
    .gallerybox img { max-height: 200px; width: auto; }

    /* Superscript / Subscript */
    sup, sub { font-size: 0.75em; line-height: 0; }

    /* Reference superscripts */
    sup.reference { font-size: 0.7em; }

    /* References section */
    .reflist {
        font-size: 0.8em;
        color: var(--secondary-color);
    }

    .reflist ol { padding-left: 2em; }

    /* Hide non-content elements */
    .ambox, .cmbox, .ombox, .tmbox,
    .sistersitebox, .side-box,
    .catlinks, #catlinks,
    .mw-empty-elt,
    .noprint,
    .mw-editsection,
    .navbox, .navbox-styles, .navbox-inner,
    .portal-bar, .portal-bar-content, .mw-portal, .portal,
    .authority-control, .mw-authority-control,
    .metadata,
    [role="navigation"],
    .succession-box,
    .mbox-small,
    .toc, #toc {
        display: none !important;
    }

    /* Sidebar */
    .sidebar, .vertical-navbox {
        float: none !important;
        width: 100% !important;
        margin: 1em 0;
        border: 1px solid var(--secondary-color);
        padding: 0.5em;
    }

    /* Horizontal rule */
    hr {
        border: none;
        border-top: 1px solid var(--secondary-color);
        opacity: 0.3;
        margin: 1.5em 0;
    }

    /* Avoid breaks inside these */
    table, figure, blockquote, .thumb, .tmulti {
        break-inside: avoid;
    }

    h2, h3, h4, h5, h6 {
        break-after: avoid;
    }

    img {
        max-width: 100%;
        height: auto;
    }

    /* Dark theme math image inversion */
    @media (prefers-color-scheme: dark) {
        .mwe-math-element img {
            filter: invert(1) hue-rotate(180deg);
        }
    }
    """

    // MARK: - JavaScript

    static let jsCode = """
    var currentPage = 0;
    var totalPages = 1;
    var pageWidth = window.innerWidth;

    function recalculate() {
        var content = document.getElementById('content');
        pageWidth = window.innerWidth;
        var mx = 80;
        var my = 80;

        var colWidth = pageWidth - 2 * mx;
        var colHeight = window.innerHeight - 2 * my;

        content.style.height = colHeight + 'px';
        content.style.padding = my + 'px ' + mx + 'px';
        content.style.columnWidth = colWidth + 'px';
        content.style.columnGap = (2 * mx) + 'px';

        void content.offsetHeight;

        totalPages = Math.max(1, Math.round(content.scrollWidth / pageWidth));

        if (currentPage >= totalPages) currentPage = totalPages - 1;
        if (currentPage < 0) currentPage = 0;

        updateTransform();
        reportPage();
    }

    function updateTransform() {
        var content = document.getElementById('content');
        content.style.transition = 'none';
        content.style.transform = 'translateX(' + (-currentPage * pageWidth) + 'px)';
        void content.offsetHeight;
    }

    function goToPage(n) {
        currentPage = Math.max(0, Math.min(n, totalPages - 1));
        updateTransform();
        reportPage();
    }

    function goToPageImmediate(n) {
        currentPage = Math.max(0, Math.min(n, totalPages - 1));
        updateTransform();
        requestAnimationFrame(function() {
            requestAnimationFrame(function() {
                try {
                    window.webkit.messageHandlers.bridge.postMessage({ action: 'snapshotReady' });
                } catch(e) {}
            });
        });
    }

    function reportPage() {
        try {
            window.webkit.messageHandlers.bridge.postMessage({
                action: 'pageInfo',
                totalPages: totalPages,
                currentPage: currentPage
            });
        } catch(e) {}
    }

    function applySettings(fontSize, fontFamily, lineSpacing, bg, text, secondary) {
        var s = document.body.style;
        s.setProperty('--font-size', fontSize + 'px');
        s.setProperty('--font-family', fontFamily);
        s.setProperty('--line-height', (1.5 + lineSpacing * 0.04));
        s.setProperty('--bg-color', bg);
        s.setProperty('--text-color', text);
        s.setProperty('--secondary-color', secondary);
        requestAnimationFrame(function() {
            requestAnimationFrame(function() {
                recalculate();
            });
        });
    }

    window.addEventListener('resize', function() {
        setTimeout(recalculate, 100);
    });

    window.addEventListener('load', function() {
        requestAnimationFrame(function() {
            requestAnimationFrame(recalculate);
        });
    });
    """
}

// MARK: - Center Region Tap Gesture

/// A tap gesture that only recognizes in the horizontal center region of its view.
/// Fails immediately for taps in the outermost 8% on each side, letting UIPageViewController
/// handle those for page turning.
private class CenterRegionTapGesture: UITapGestureRecognizer {
    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent) {
        super.touchesBegan(touches, with: event)
        guard let touch = touches.first, let view = self.view else { return }
        let x = touch.location(in: view).x
        let width = view.bounds.width
        if x <= width * 0.08 || x >= width * 0.92 {
            state = .failed
        }
    }
}

// MARK: - Weak Script Message Handler (breaks WKUserContentController retain cycle)

private class WeakScriptMessageHandler: NSObject, WKScriptMessageHandler {
    weak var delegate: WKScriptMessageHandler?

    init(_ delegate: WKScriptMessageHandler) {
        self.delegate = delegate
    }

    func userContentController(
        _ userContentController: WKUserContentController,
        didReceive message: WKScriptMessage
    ) {
        delegate?.userContentController(userContentController, didReceive: message)
    }
}

// MARK: - Snapshot Page Controller

final class SnapshotPageController: UIViewController {
    var pageIndex: Int = 0
    private var imageView: UIImageView?

    override func viewDidLoad() {
        super.viewDidLoad()
        let iv = UIImageView()
        iv.contentMode = .scaleToFill
        iv.clipsToBounds = true
        iv.frame = view.bounds
        iv.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(iv)
        imageView = iv
    }

    func setSnapshot(_ image: UIImage?) {
        imageView?.image = image
    }
}
