import SwiftUI
import SwiftData
import UIKit

/// Locks regular iPhones to portrait while leaving iPad and iPhone Duo free to rotate.
/// Info.plist still declares every orientation so the Duo and iPad can use them; this
/// delegate narrows the choice per-window based on the device shape.
final class OrientationAppDelegate: NSObject, UIApplicationDelegate {
    func application(_ application: UIApplication,
                     supportedInterfaceOrientationsFor window: UIWindow?) -> UIInterfaceOrientationMask {
        guard let screenBounds = window?.screen.bounds else { return .allButUpsideDown }
        // iPad: let the OS decide (portrait + landscape + upside down).
        if UIDevice.current.userInterfaceIdiom == .pad { return .all }
        // iPhone Duo's inner screen is much larger than any phone — its shortest side
        // comfortably exceeds 500pt, while every non-foldable iPhone stays well under it.
        let shortSide = min(screenBounds.width, screenBounds.height)
        if shortSide > 500 { return .allButUpsideDown }
        return .portrait
    }
}

@main
struct FutsalManagerApp: App {
    @UIApplicationDelegateAdaptor(OrientationAppDelegate.self) private var orientationDelegate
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
