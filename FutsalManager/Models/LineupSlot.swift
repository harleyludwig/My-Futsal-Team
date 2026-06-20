import Foundation
import SwiftData

@Model
final class LineupSlot {
    var id: UUID = UUID()
    var positionKey: String = ""
    var playerQueue: String = ""   // comma-separated UUIDs, ordered; max 3
    var season: Season? = nil

    init(positionKey: String, season: Season) {
        self.id = UUID()
        self.positionKey = positionKey
        self.season = season
    }
}
