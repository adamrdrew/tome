# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Build & Run

iPad-only app with no external dependencies. Uses only Apple frameworks (SwiftUI, SwiftData, UIKit, Foundation).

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

**Data flow:** WikipediaService → Article → Views → HTMLContentParser → ContentBlock → ContentBlockFormatter → ReaderPage → TextPaginator

### Layers

- **Models/** — `Article` (API data), `SavedArticle` (SwiftData persistence), `ReadingSettings` (@Observable + UserDefaults), `ContentBlock` (heading/paragraph/image enum)
- **Services/** — `WikipediaService` (async/await, parallel fetches via `withTaskGroup`, REST + Action APIs, custom User-Agent header)
- **Views/** — SwiftUI views. `ContentView` handles tab routing. `LibraryView` shows bookshelf grid. `ReaderView` uses `TabView(.page)` for page-turning. `BookFlipOverlay` animates book opening.
- **Utilities/** — `TextPaginator` (TextKit 1 `NSLayoutManager` for reliable page splitting — TextKit 2 is intentionally avoided), `HTMLContentParser` (regex-based Wikipedia HTML cleanup), `WikitextFormatter` (typography/layout via `NSAttributedString`)

### Key Patterns

```swift
// SwiftData queries
@Query(sort: \SavedArticle.dateAdded, order: .reverse) var savedArticles: [SavedArticle]

// Environment-injected settings
@Environment(ReadingSettings.self) private var settings

// Wikipedia API calls
let article = try await WikipediaService.getSummary(title: title)

// Pagination
let pages = TextPaginator.paginate(text: content, pageSize: size, font: settings.uiFont, lineSpacing: settings.lineSpacing)
```

### Design System

- Wooden bookshelf UI with hash-based gradient book covers (10-color palette) and optional hero images
- 4 reader themes: White, Sepia (default), Gray, Black
- 6 serif fonts: Georgia (default), Palatino, Baskerville, Iowan Old Style, Charter, Times New Roman
- Configurable font size and line spacing
