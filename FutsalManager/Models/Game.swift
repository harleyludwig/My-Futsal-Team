import Foundation
import SwiftData

@Model
final class Game {
    var id: UUID = UUID()
    var name: String = ""
    var date: Date = Date()
    var opponentName: String = ""
    var location: String = ""
    var ourScore: Int = 0
    var opponentScore: Int = 0

    /// "scheduled" — upcoming, no result yet.
    /// "completed" — result entered, locked into the record.
    /// Defaults to "completed" so legacy games (created before this field existed)
    /// migrate cleanly into the Completed section instead of looking like upcoming.
    var status: String = "completed"

    @Relationship var season: Season? = nil

    @Relationship(deleteRule: .cascade, inverse: \GoalEvent.game)
    var goals: [GoalEvent]? = nil

    @Relationship(deleteRule: .cascade, inverse: \GoalieAppearance.game)
    var goalieAppearances: [GoalieAppearance]? = nil

    init() {
        self.id = UUID()
        self.date = Date()
        self.status = "completed"
    }
}

extension Game {
    var isScheduled: Bool { status == "scheduled" }
    var isCompleted: Bool { status == "completed" }
}
