import SwiftUI
import SwiftData

@main
struct asoApp: App {
    var sharedModelContainer: ModelContainer = {
        let schema = Schema([
            ASOApp.self,
            Keyword.self,
            SearchResult.self,
            AppMetadata.self,
            KeywordSuggestion.self,
            KeywordGroup.self,
            KeywordTag.self,
            CategoryRank.self,
            CompetitorSnapshot.self,
        ])
        let modelConfiguration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)

        do {
            return try ModelContainer(for: schema, configurations: [modelConfiguration])
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
    }()

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(sharedModelContainer)
        .commands {
            MethodologyCommands()
        }

        Settings {
            SettingsView()
                .modelContainer(sharedModelContainer)
        }

        Window("Methodology", id: "methodology") {
            MethodologyView()
                .frame(minWidth: 600, minHeight: 500)
        }
    }
}

struct MethodologyCommands: Commands {
    @Environment(\.openWindow) private var openWindow

    var body: some Commands {
        CommandGroup(replacing: .help) {
            Button("ASO Methodology") {
                openWindow(id: "methodology")
            }
        }
    }
}
