# Tome

A Wikipedia reader for iPad with a book-like reading experience. Articles are rendered with full HTML fidelity and presented with native page curl animations, themed reading modes, and a wooden bookshelf library.

## Features

- Search and save Wikipedia articles for offline reading
- WKWebView-based reader with CSS multi-column pagination and native page curl transitions
- 4 reading themes: White, Sepia, Gray, Black
- 6 serif fonts with adjustable size and line spacing
- Bookshelf UI with gradient book covers and hero images
- Bookmarks and page position persistence

## Requirements

- Xcode 26+
- iOS 26.2+
- iPad only

## Dependencies

None. Tome uses only Apple frameworks: SwiftUI, SwiftData, WebKit, UIKit, and Foundation.

## Building

```bash
xcodebuild -project Tome.xcodeproj -scheme Tome \
  -destination 'platform=iOS Simulator,name=iPad Pro 13-inch (M5)' build
```

Or open `Tome.xcodeproj` in Xcode and run with Cmd+R.

## License

GPLv3 — see [LICENSE](LICENSE).
