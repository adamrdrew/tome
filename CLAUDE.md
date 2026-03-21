# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Build & Run

iPad-only app with no external dependencies. Uses only Apple frameworks (SwiftUI, SwiftData, WebKit, UIKit, Foundation).

```bash
# Build from command line
xcodebuild -project Tome.xcodeproj -scheme Tome -destination 'platform=iOS Simulator,name=iPad Pro 13-inch (M5)' build

# Open in Xcode and run with ⌘R
open Tome.xcodeproj
```

No tests exist in the project currently.

## Build Settings

- **Deployment:** iOS 26.2, iPad only (`TARGETED_DEVICE_FAMILY = 2`)
- **Swift:** 5.0 with `SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor` (all code is MainActor-isolated by default)
- **Bundle ID:** adamrdrew.Tome
- **Project format:** PBXFileSystemSynchronizedRootGroup (auto-discovers files in `Tome/` folder — no manual file registration needed)

## Architecture

**Data flow:** WikipediaService → Article → Views → ArticleWebView (WKWebView with CSS column pagination)

### Layers

- **Models/** — `Article` (API data + cached thumbnail), `SavedArticle` (SwiftData persistence with fullContent and thumbnailImageData), `ReadingSettings` (@Observable + UserDefaults, includes CSS helper properties for themes and fonts), `OpenArticle` (per-article state for multi-tab reader: article, content, currentPage, totalPages)
- **Services/** — `WikipediaService` (async/await, parallel fetches via `withTaskGroup`, REST + Action APIs, custom User-Agent header)
- **Views/** — SwiftUI views. `ContentView` handles tab routing. `LibraryView` shows bookshelf grid. `ReaderView` hosts `ArticleWebView` with floating controls and multi-article tab management. `ArticleTabBar` renders the sliding tab panel with book-edge visual. `BookFlipOverlay` animates book opening from shelf. `ArticleWebView` wraps WKWebView with CSS multi-column pagination, JS touch handling, and proximity-based link detection.

### Reader Architecture (ArticleWebView)

The reader uses WKWebView to render full Wikipedia HTML natively — supporting tables, math notation, lists, blockquotes, images, and all wikitext content. Key design:

- **CSS multi-column layout** for pagination (same technique as ePub readers / Apple Books)
- **UIPageViewController** with `.pageCurl` transition wraps snapshot images of each page for physical page-turn feel
- **JavaScript** handles page counting, translateX navigation, and snapshot coordination via `webkit.messageHandlers.bridge.postMessage`
- **CSS custom properties** (`--font-size`, `--bg-color`, etc.) enable live theme/font changes without page reload via `applySettings()` JS function
- **CenterRegionTapGesture** custom gesture recognizer (8%-92% center zone) allows link taps in the center while preserving page-turn taps on edges
- **Proximity-based link detection** searches all `<a>` elements within 24px of tap using `getClientRects()` instead of single-pixel `elementFromPoint`
- **Base URL** set to `https://en.wikipedia.org` so relative image URLs resolve
- Settings passed as value types (not @Observable) so SwiftUI detects changes in `updateUIView`

### Multi-Article Tab System

- `ReaderView` manages `[OpenArticle]` array + `activeArticleID` for multiple open articles
- Tapping a Wikipedia link loads the article in a new tab (appends to openArticles array)
- `ArticleWebView` keyed with `.id(activeArticleID)` forces WKWebView recreation on tab switch
- **Sliding tab panel**: tab area slides in from the right edge with spring animation; collapsed state shows 14px peek bars
- **ArticleTabBar** renders: book spine (4px), vertical page-edge lines (Canvas, 24px), glossy horizontal tabs with djb2-hash-derived colors
- Bookmarks use `modelContext.fetch()` with `FetchDescriptor` instead of `@Query` (supports any active article)
- Page flipping disabled when tabs are expanded; tap dimmed content to collapse

### Data Persistence

- SwiftData with explicit `try? modelContext.save()` after every mutation (auto-save doesn't flush reliably before app termination)
- `SavedArticle` stores: article metadata, `fullContent` (cached HTML), `thumbnailImageData` (@Attribute(.externalStorage))
- Both `ArticlePreviewSheet` and `BookFlipOverlay` check for cached content before fetching from Wikipedia
- Thumbnail images downloaded and cached when saving an article

### Key Patterns

```swift
// SwiftData queries
@Query(sort: \SavedArticle.dateAdded, order: .reverse) var savedArticles: [SavedArticle]

// Dynamic SwiftData fetch (used in ReaderView for multi-article bookmarks)
var descriptor = FetchDescriptor<SavedArticle>(predicate: #Predicate { $0.pageId == pageId })
descriptor.fetchLimit = 1
let saved = try? modelContext.fetch(descriptor).first

// Environment-injected settings
@Environment(ReadingSettings.self) private var settings

// Wikipedia API calls
let article = try await WikipediaService.getSummary(title: title)

// CSS theme properties
settings.theme.cssBackgroundColor  // "rgb(245, 235, 214)"
settings.serifFont.cssName         // "Georgia, serif"

// Deterministic color from string (used for tab colors)
ArticleTabBar.tabColor(for: title)  // djb2 hash → Color(hue:saturation:brightness:)
```

### Design System

- Wooden bookshelf UI with hash-based gradient book covers (10-color palette, no browns) and optional hero images
- 4 reader themes: White, Sepia (default), Gray, Black
- 6 serif fonts: Georgia (default), Palatino, Baskerville, Iowan Old Style, Charter, Times New Roman
- Configurable font size and line spacing
- Reader floating controls: circular dismiss (top-right), settings (bottom-right), page capsule (bottom-center) — toggle on center tap
- Tab panel: book spine + vertical page-edge lines + glossy aqua-style tabs with iOS 2009-era highlight gradients
