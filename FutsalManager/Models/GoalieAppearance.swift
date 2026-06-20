import Foundation
import SwiftData

/// One goalie's stint in a single game. A game can have multiple of these
/// (e.g. when keeper duty rotates between two players).
@Model
final class GoalieAppearance {
    var id: UUID = UUID()
    var goalieName: String = ""    // denormalized so stats survive player deletion
    var saves: Int = 0

    @Relationship var game: Game? = nil

    init(goalieName: String, saves: Int) {
        self.id = UUID()
        self.goalieName = goalieName
        self.saves = saves
    }
}
