import Foundation
import SwiftData

@Model
final class GoalEvent {
    var id: UUID = UUID()
    var timestamp: Date = Date()
    var isOurGoal: Bool = true

    /// Display names (kept even if the player is renamed or deleted later —
    /// so historical game detail rows always show who scored).
    var scorerName: String? = nil
    var assistName: String? = nil

    /// Stable player IDs used for stat attribution. Set alongside the names
    /// when the goal is logged. Stats are bumped/reversed by ID so renaming
    /// a player doesn't break stat reconciliation on delete.
    var scorerID: UUID? = nil
    var assistID: UUID? = nil

    @Relationship var game: Game? = nil

    init(isOurGoal: Bool,
         scorerName: String? = nil,
         assistName: String? = nil,
         scorerID: UUID? = nil,
         assistID: UUID? = nil) {
        self.id = UUID()
        self.timestamp = Date()
        self.isOurGoal = isOurGoal
        self.scorerName = scorerName
        self.assistName = assistName
        self.scorerID = scorerID
        self.assistID = assistID
    }
}
