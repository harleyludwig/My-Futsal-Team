import Foundation
import SwiftData
import SwiftUI

@Model
final class Season {
    var id: UUID = UUID()
    var name: String = ""
    var teamName: String = ""
    var startDate: Date = Date()
    var endDate: Date? = nil
    var isActive: Bool = true
    var selectedFormation: String = "2-2 Balanced"

    // Team branding (user-customizable)
    var logoData: Data? = nil
    var primaryColorHex: String = "#0A84FF"    // default iOS blue
    var secondaryColorHex: String = "#FF9500"  // default iOS orange

    @Relationship(deleteRule: .cascade, inverse: \Player.season)
    var players: [Player]? = nil

    @Relationship(deleteRule: .cascade, inverse: \LineupSlot.season)
    var lineupSlots: [LineupSlot]? = nil

    @Relationship(deleteRule: .cascade, inverse: \Game.season)
    var games: [Game]? = nil

    init(name: String) {
        self.id = UUID()
        self.name = name
        self.startDate = Date()
        self.isActive = true
        self.selectedFormation = "2-2 Balanced"
    }
}

// MARK: - Theme & Record helpers

extension Season {
    /// User-customizable primary color (set via Settings → ColorPicker).
    var primaryColor: Color {
        Color(hex: primaryColorHex) ?? .blue
    }

    /// User-customizable secondary/accent color.
    var secondaryColor: Color {
        Color(hex: secondaryColorHex) ?? .orange
    }

    private var completedGames: [Game] {
        (games ?? []).filter { $0.status == "completed" }
    }

    var wins: Int   { completedGames.filter { $0.ourScore >  $0.opponentScore }.count }
    var losses: Int { completedGames.filter { $0.ourScore <  $0.opponentScore }.count }
    var draws: Int  { completedGames.filter { $0.ourScore == $0.opponentScore }.count }

    var goalsFor: Int     { completedGames.map(\.ourScore).reduce(0, +) }
    var goalsAgainst: Int { completedGames.map(\.opponentScore).reduce(0, +) }
    var goalDifferential: Int { goalsFor - goalsAgainst }
}
