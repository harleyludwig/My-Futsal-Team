import SwiftUI
import SwiftData

@main
struct FutsalManagerApp: App {
    let container: ModelContainer
    let isUsingCloudKit: Bool
    let cloudKitFailReason: String?

    init() {
        let schema = Schema([
            Player.self,
            Season.self,
            LineupSlot.self,
            Game.self,
            GoalEvent.self,
            GoalieAppearance.self,
        ])

        // 1. Try CloudKit
        do {
            let config = ModelConfiguration(
                schema: schema,
                cloudKitDatabase: .private("iCloud.com.futsalmanager.FutsalManager")
            )
            container = try ModelContainer(for: schema, configurations: [config])
            isUsingCloudKit = true
            cloudKitFailReason = nil
            return
        } catch {
            print("⚠️ CloudKit container failed: \(error)")
            // Fall through to local store
            cloudKitFailReason = error.localizedDescription
        }

        // 2. Fall back to local store (no sync between devices)
        do {
            container = try ModelContainer(for: schema)
            isUsingCloudKit = false
            return
        } catch {
            print("⚠️ Local store also failed, wiping: \(error)")
        }

        // 3. Last resort: wipe store and recreate
        let support = URL.applicationSupportDirectory
        if let files = try? FileManager.default.contentsOfDirectory(at: support, includingPropertiesForKeys: nil) {
            files.filter { $0.lastPathComponent.contains(".store") }
                 .forEach { try? FileManager.default.removeItem(at: $0) }
        }
        container = try! ModelContainer(for: schema)
        isUsingCloudKit = false
    }

    var body: some Scene {
        WindowGroup {
            ContentView(isUsingCloudKit: isUsingCloudKit, cloudKitFailReason: cloudKitFailReason)
        }
        .modelContainer(container)
    }
}
