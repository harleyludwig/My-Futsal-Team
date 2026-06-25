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

    // Onboarding output
    /// "Boys" | "Girls" | "Co-ed"
    var teamType: String = "Co-ed"
    /// "Grade" | "Age" | "BirthYear"
    var trackingMode: String = "Grade"
    /// "photo" | "emoji" — controls how the team image renders
    var imageMode: String = "photo"
    /// Single emoji character when imageMode == "emoji"
    var emojiSymbol: String = ""
    /// False until OnboardingView's final step runs; gates the tab UI
    var onboardingComplete: Bool = false

    @Relationship(deleteRule: .cascade, inverse: \Player.season)
    var players: [Player]? = nil

    @Relationship(deleteRule: .cascade, inverse: \LineupSlot.season)
    var lineupSlots: [LineupSlot]? = nil

    @Relationship(deleteRule: .cascade, inverse: \Game.season)
    var games: [Game]? = nil

    @Relationship(deleteRule: .cascade, inverse: \FormTemplate.season)
    var formTemplates: [FormTemplate]? = nil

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
    /// This is the raw stored color — use `primaryColorAdjusted(for:)` for
    /// any UI that paints on a system background.
    var primaryColor: Color {
        Color(hex: primaryColorHex) ?? .blue
    }

    /// User-customizable secondary/accent color (raw stored value).
    var secondaryColor: Color {
        Color(hex: secondaryColorHex) ?? .orange
    }

    /// Primary color, nudged for readable contrast against the current
    /// color scheme. Use this for any text, icon, or border that sits on a
    /// system background — otherwise pure black/white blend in.
    func primaryColorAdjusted(for scheme: ColorScheme) -> Color {
        primaryColor.adjustedForContrast(against: scheme)
    }

    /// Secondary/accent color, nudged for readable contrast.
    func secondaryColorAdjusted(for scheme: ColorScheme) -> Color {
        secondaryColor.adjustedForContrast(against: scheme)
    }

    /// Co-ed seasons display gender markings on the roster and color tokens
    /// by gender. Boys-only or Girls-only seasons hide the gender UI entirely.
    var isCoed: Bool { teamType == "Co-ed" }

    /// Valid range for `Player.trackingValue` given this season's mode.
    var trackingBounds: ClosedRange<Int> {
        switch trackingMode {
        case "Age":
            return 4...18
        case "BirthYear":
            let currentYear = Calendar.current.component(.year, from: Date())
            return (currentYear - 25)...(currentYear - 4)
        default: // "Grade"
            return 1...12
        }
    }

    /// Display label for the tracking field in player UI.
    var trackingLabel: String {
        switch trackingMode {
        case "Age":       return "Age"
        case "BirthYear": return "Birth Year"
        default:          return "Grade"
        }
    }

    /// Format a tracking value for display ("Grade 5", "Age 10", "2014").
    func formatTrackingValue(_ v: Int) -> String {
        switch trackingMode {
        case "Age":       return "Age \(v)"
        case "BirthYear": return "\(v)"
        default:          return "Grade \(v)"
        }
    }

    /// Default tracking value used when creating a new player — center of the range.
    var defaultTrackingValue: Int {
        let b = trackingBounds
        return (b.lowerBound + b.upperBound) / 2
    }

    private var completedGames: [Game] {
        (games ?? []).filter { $0.status == "completed" }
    }

    var wins: Int   { completedGames.filter { $0.ourScore >  $0.opponentScore }.count }
    var losses: Int { completedGames.filter { $0.ourScore <  $0.opponentScore }.count }
    var draws: Int  { completedGames.filter { $0.ourScore == $0.opponentScore }.count }

    /// Soonest upcoming scheduled game (must be in the future), or nil if none.
    /// Past-dated scheduled games (forgotten by the coach) are excluded so the
    /// Home page's "Next Game" card doesn't surface stale entries indefinitely.
    var nextGame: Game? {
        let now = Date()
        return (games ?? [])
            .filter { $0.status == "scheduled" && $0.date >= now }
            .min(by: { $0.date < $1.date })
    }
}
