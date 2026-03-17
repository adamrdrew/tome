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

- **Models/** — `Article` (API data + cached thumbnail), `SavedArticle` (SwiftData persistence with fullContent and thumbnailImageData), `ReadingSettings` (@Observable + UserDefaults, includes CSS helper properties for themes and fonts)
- **Services/** — `WikipediaService` (async/await, parallel fetches via `withTaskGroup`, REST + Action APIs, custom User-Agent header)
- **Views/** — SwiftUI views. `ContentView` handles tab routing. `LibraryView` shows bookshelf grid. `ReaderView` hosts `ArticleWebView` with controls overlay. `BookFlipOverlay` animates book opening from shelf. `ArticleWebView` wraps WKWebView with CSS multi-column pagination and JS touch handling.

### Reader Architecture (ArticleWebView)

The reader uses WKWebView to render full Wikipedia HTML natively — supporting tables, math notation, lists, blockquotes, images, and all wikitext content. Key design:

- **CSS multi-column layout** for pagination (same technique as ePub readers / Apple Books)
- **JavaScript** handles page counting, translateX navigation, swipe/tap detection
- **CSS custom properties** (`--font-size`, `--bg-color`, etc.) enable live theme/font changes without page reload via `applySettings()` JS function
- **Base URL** set to `https://en.wikipedia.org` so relative image URLs resolve
- Settings passed as value types (not @Observable) so SwiftUI detects changes in `updateUIView`

### Data Persistence

- SwiftData with explicit `try? modelContext.save()` after every mutation (auto-save doesn't flush reliably before app termination)
- `SavedArticle` stores: article metadata, `fullContent` (cached HTML), `thumbnailImageData` (@Attribute(.externalStorage))
- Both `ArticlePreviewSheet` and `BookFlipOverlay` check for cached content before fetching from Wikipedia
- Thumbnail images downloaded and cached when saving an article

### Key Patterns

```swift
// SwiftData queries
@Query(sort: \SavedArticle.dateAdded, order: .reverse) var savedArticles: [SavedArticle]

// Environment-injected settings
@Environment(ReadingSettings.self) private var settings

// Wikipedia API calls
let article = try await WikipediaService.getSummary(title: title)

// CSS theme properties
settings.theme.cssBackgroundColor  // "rgb(245, 235, 214)"
settings.serifFont.cssName         // "Georgia, serif"
```

### Design System

- Wooden bookshelf UI with hash-based gradient book covers (10-color palette, no browns) and optional hero images
- 4 reader themes: White, Sepia (default), Gray, Black
- 6 serif fonts: Georgia (default), Palatino, Baskerville, Iowan Old Style, Charter, Times New Roman
- Configurable font size and line spacing
