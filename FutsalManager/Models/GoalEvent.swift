import Foundation
import SwiftData

@Model
final class GoalEvent {
    var id: UUID = UUID()
    var timestamp: Date = Date()
    var isOurGoal: Bool = true
    var scorerName: String? = nil
    var assistName: String? = nil

    @Relationship var game: Game? = nil

    init(isOurGoal: Bool, scorerName: String? = nil, assistName: String? = nil) {
        self.id = UUID()
        self.timestamp = Date()
        self.isOurGoal = isOurGoal
        self.scorerName = scorerName
        self.assistName = assistName
    }
}
