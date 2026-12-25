import Foundation
import StoreKit
import SwiftUI

/// App Store identifiers, share copy, and the in-app review gating logic.
///
/// Keeping the constants here (not scattered across views) means there is a
/// single place to change the App Store ID, the share blurb, or the review
/// threshold without hunting through screens.
enum AppMarketing {
    /// App Store product ID for My Futsal Team.
    static let appStoreID = "6785046368"

    /// App Store product page — used by ShareLink.
    static let appStoreURL = URL(string: "https://apps.apple.com/us/app/my-futsal-team/id\(appStoreID)")!

    /// Deep link that opens the App Store straight to the write-a-review form.
    /// `?action=write-review` is Apple's documented way to deep-link reviewers.
    static let writeReviewURL = URL(string: "https://apps.apple.com/app/id\(appStoreID)?action=write-review")!

    /// Share-sheet message used from Settings and the post-game detail screen.
    static let shareMessage = "I run my youth futsal team with My Futsal Team — roster, lineups and game stats, no accounts or subscriptions."

    /// How many completed games before we consider asking for a review.
    static let reviewThreshold = 3

    /// Current CFBundleShortVersionString, used as the key under which we
    /// remember "already asked this release" so a user isn't nagged on every
    /// release train for the same opinion.
    static var currentAppVersion: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0"
    }

    // MARK: - Review prompt gating

    /// Call from the game-finalize code path, after the SwiftData save, with
    /// the `@Environment(\.requestReview)` action from the enclosing view.
    ///
    /// Behaviour:
    ///   - increments the completed-game counter in UserDefaults;
    ///   - on the Nth completion (N = `reviewThreshold`), asks StoreKit to
    ///     surface its own review prompt — StoreKit still has the final say
    ///     over whether the sheet appears, capped to the system's own limit;
    ///   - records the app version we asked under so we won't ask again this
    ///     version.
    ///
    /// Not called mid-game or during lineup editing — the only caller is the
    /// "Save" button on the enter-results flow.
    @MainActor
    static func recordCompletedGameAndMaybeAskForReview(requestReview: RequestReviewAction) {
        let defaults = UserDefaults.standard
        let newCount = defaults.integer(forKey: AppSettingKeys.completedGameCount) + 1
        defaults.set(newCount, forKey: AppSettingKeys.completedGameCount)

        guard newCount == reviewThreshold else { return }
        guard defaults.string(forKey: AppSettingKeys.lastReviewPromptVersion) != currentAppVersion else { return }

        requestReview()
        defaults.set(currentAppVersion, forKey: AppSettingKeys.lastReviewPromptVersion)
    }
}
