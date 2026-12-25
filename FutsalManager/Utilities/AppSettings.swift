import Foundation

/// Keys for global app settings stored in UserDefaults (via @AppStorage in Views).
/// These are app-wide rather than per-season, so they don't live in the SwiftData model.
enum AppSettingKeys {
    static let showTopScorers    = "showTopScorers"     // default true
    static let showTopAssists    = "showTopAssists"     // default true
    static let showTopGoalies    = "showTopGoalies"     // default true
    static let courtTutorialDone = "courtTutorialDone"  // default false
    static let colorSchemeMode   = "colorSchemeMode"    // "system" | "light" | "dark"

    // Review-prompt gating (see AppMarketing).
    static let completedGameCount      = "completedGameCount"       // Int, lifetime
    static let lastReviewPromptVersion = "lastReviewPromptVersion"  // String, CFBundleShortVersionString we last prompted under
}
