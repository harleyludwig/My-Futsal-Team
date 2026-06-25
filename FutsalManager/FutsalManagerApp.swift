import SwiftUI
import SwiftData

@main
struct FutsalManagerApp: App {
    let container: ModelContainer

    init() {
        let schema = Schema([
            Player.self,
            Season.self,
            LineupSlot.self,
            Game.self,
            GoalEvent.self,
            GoalieAppearance.self,
            FormTemplate.self,
            FormCompletion.self,
        ])

        // Local-only ModelContainer (no CloudKit — this is the distribution build).
        do {
            container = try ModelContainer(for: schema)
            return
        } catch {
            print("⚠️ Local store failed, wiping and retrying: \(error)")
        }

        // Last resort: wipe any existing store files and recreate.
        let support = URL.applicationSupportDirectory
        if let files = try? FileManager.default.contentsOfDirectory(at: support, includingPropertiesForKeys: nil) {
            files.filter { $0.lastPathComponent.contains(".store") }
                 .forEach { try? FileManager.default.removeItem(at: $0) }
        }
        container = try! ModelContainer(for: schema)
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(container)
    }
}
