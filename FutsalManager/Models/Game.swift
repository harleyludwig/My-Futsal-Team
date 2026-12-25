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

    /// Game-specific formation. Empty string inherits `season.selectedFormation`.
    var plannedFormation: String = ""

    /// Game-specific starting lineup, encoded as JSON `[positionKey: playerUUIDString]`.
    /// Empty string = no plan yet.
    var plannedLineupJSON: String = ""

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

    /// Formation planned for this game: the game's own override, or the season's default.
    func effectiveFormationName(seasonDefault: String) -> String {
        plannedFormation.isEmpty ? seasonDefault : plannedFormation
    }

    /// Decoded planned lineup map: positionKey → player UUID.
    var plannedLineup: [String: UUID] {
        get {
            guard let data = plannedLineupJSON.data(using: .utf8),
                  let raw = try? JSONDecoder().decode([String: String].self, from: data) else {
                return [:]
            }
            var out: [String: UUID] = [:]
            for (k, v) in raw { if let id = UUID(uuidString: v) { out[k] = id } }
            return out
        }
        set {
            let raw: [String: String] = newValue.reduce(into: [:]) { $0[$1.key] = $1.value.uuidString }
            if let data = try? JSONEncoder().encode(raw),
               let s = String(data: data, encoding: .utf8) {
                plannedLineupJSON = s
            } else {
                plannedLineupJSON = ""
            }
        }
    }
}
