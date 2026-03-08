import SwiftUI
import SwiftData

@main
struct TomeApp: App {
    @State private var settings = ReadingSettings()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(settings)
                .modelContainer(for: SavedArticle.self)
        }
    }
}
