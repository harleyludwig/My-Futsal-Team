import Foundation
import SwiftData

/// Hidden developer affordance: seed the given season with a representative
/// roster, form templates, and game schedule for demos / screenshots / testing.
///
/// Triggered by a long-press on the Home page team logo. Idempotent in the
/// sense that re-running won't crash, but will *append* — useful if you want
/// to test bigger rosters, but tap once for a clean demo.
enum SampleData {
    /// Populate the season with sample players, forms, and games.
    @MainActor
    static func populate(into season: Season, context: ModelContext) {
        seedFormTemplates(into: season, context: context)
        let players = seedPlayers(into: season, context: context)
        seedSchedule(into: season, players: players, context: context)
        try? context.save()
    }

    // MARK: - Form templates

    private static func seedFormTemplates(into season: Season, context: ModelContext) {
        let templates = ["Parent Waiver", "Photo Release", "Medical Authorization"]
        if season.formTemplates == nil { season.formTemplates = [] }
        for (i, name) in templates.enumerated() {
            let t = FormTemplate(name: name, sortOrder: i)
            t.season = season
            season.formTemplates?.append(t)
            context.insert(t)
        }
    }

    // MARK: - Players

    private static let roster: [(name: String, jersey: String, gender: String, phone: String)] = [
        ("Alice Chen",       "7",  "Girl", "555-0101"),
        ("Bobby Martinez",   "10", "Boy",  "555-0102"),
        ("Carmen Diaz",      "5",  "Girl", "555-0103"),
        ("David Kim",        "11", "Boy",  "555-0104"),
        ("Emma Watson",      "3",  "Girl", "555-0105"),
        ("Finn O'Brien",     "8",  "Boy",  ""),
        ("Grace Park",       "12", "Girl", "555-0107"),
        ("Henry Walker",     "9",  "Boy",  "555-0108"),
        ("Isla Rodriguez",   "4",  "Girl", "555-0109"),
        ("Jake Thompson",    "1",  "Boy",  ""),
        ("Kira Patel",       "6",  "Girl", "555-0111"),
        ("Liam Foster",      "2",  "Boy",  "555-0112"),
    ]

    private static func seedPlayers(into season: Season, context: ModelContext) -> [Player] {
        let baseTracking = season.defaultTrackingValue
        var players: [Player] = []

        for entry in roster {
            // For non-coed seasons, all players take the team's gender.
            let gender: String
            switch season.teamType {
            case "Boys":  gender = "Boy"
            case "Girls": gender = "Girl"
            default:      gender = entry.gender
            }

            let player = Player(
                name: entry.name,
                trackingValue: baseTracking,
                gender: gender
            )
            player.jerseyNumber = entry.jersey
            player.parentPhone = entry.phone
            player.season = season
            if season.players == nil { season.players = [] }
            season.players?.append(player)
            context.insert(player)

            // FormCompletions: first two templates signed for most players,
            // medical pending — gives the roster a realistic mix.
            for (idx, template) in (season.formTemplates ?? []).enumerated() {
                let signed = idx < 2
                let c = FormCompletion(isSigned: signed)
                c.template = template
                c.player = player
                context.insert(c)
            }

            players.append(player)
        }
        return players
    }

    // MARK: - Schedule

    /// (daysOffset, oursScore, opponentScore, opponentName, location,
    ///  scorerIndices, assistIndices, goalieIndex, goalieSaves)
    private struct CompletedGameSpec {
        let daysAgo: Int
        let ours: Int
        let theirs: Int
        let opponent: String
        let location: String
        let scorers: [Int]            // index into `players`
        let assists: [Int?]           // index into `players`, nil for unassisted
        let goalie: Int
        let goalieSaves: Int
    }

    private static let completedGames: [CompletedGameSpec] = [
        .init(daysAgo: 21, ours: 3, theirs: 2,
              opponent: "Lions",    location: "Memorial Field",
              scorers: [0, 1, 0], assists: [nil, 2, 3],
              goalie: 4, goalieSaves: 8),
        .init(daysAgo: 14, ours: 1, theirs: 4,
              opponent: "Eagles",   location: "Lincoln Sports Center",
              scorers: [1], assists: [7],
              goalie: 5, goalieSaves: 4),
        .init(daysAgo: 7,  ours: 2, theirs: 2,
              opponent: "Bears",    location: "Home Gym",
              scorers: [0, 2], assists: [6, nil],
              goalie: 4, goalieSaves: 10),
    ]

    private static let upcomingOpponents = ["Sharks", "Cougars", "Hawks", "Tigers", "Wolves"]
    private static let upcomingLocations = ["Pioneer Arena", "Memorial Field", "Riverside Court",
                                            "Home Gym", "Westside Gym"]

    private static func seedSchedule(into season: Season,
                                     players: [Player],
                                     context: ModelContext) {
        if season.games == nil { season.games = [] }
        let cal = Calendar.current
        let now = Date()

        // Completed games
        for spec in completedGames {
            guard let date = cal.date(byAdding: .day, value: -spec.daysAgo, to: now) else { continue }

            let game = Game()
            game.date = date
            game.opponentName = spec.opponent
            game.location = spec.location
            game.ourScore = spec.ours
            game.opponentScore = spec.theirs
            game.status = "completed"
            game.season = season
            context.insert(game)
            season.games?.append(game)

            // Goals
            for (i, scorerIdx) in spec.scorers.enumerated() {
                let scorer = players[safe: scorerIdx]
                let assistIdx = i < spec.assists.count ? spec.assists[i] : nil
                let assist = assistIdx.flatMap { players[safe: $0] }

                let goal = GoalEvent(
                    isOurGoal: true,
                    scorerName: scorer?.name,
                    assistName: assist?.name,
                    scorerID: scorer?.id,
                    assistID: assist?.id
                )
                goal.timestamp = date
                goal.game = game
                context.insert(goal)
                if game.goals == nil { game.goals = [] }
                game.goals?.append(goal)

                scorer?.totalGoals += 1
                assist?.totalAssists += 1
            }

            // Goalie
            if let goalie = players[safe: spec.goalie] {
                let app = GoalieAppearance(
                    goalieName: goalie.name,
                    saves: spec.goalieSaves,
                    goalieID: goalie.id
                )
                app.game = game
                context.insert(app)
                if game.goalieAppearances == nil { game.goalieAppearances = [] }
                game.goalieAppearances?.append(app)
                goalie.totalSaves += spec.goalieSaves
            }
        }

        // Upcoming games — 1, 2, 3, 4, 5 weeks from now at 10am
        for (i, opponent) in upcomingOpponents.enumerated() {
            guard var date = cal.date(byAdding: .day, value: (i + 1) * 7, to: now) else { continue }
            // Snap to 10:00 AM
            var comps = cal.dateComponents([.year, .month, .day], from: date)
            comps.hour = 10
            comps.minute = 0
            date = cal.date(from: comps) ?? date

            let game = Game()
            game.date = date
            game.opponentName = opponent
            game.location = upcomingLocations[i % upcomingLocations.count]
            game.ourScore = 0
            game.opponentScore = 0
            game.status = "scheduled"
            game.season = season
            context.insert(game)
            season.games?.append(game)
        }
    }
}

// MARK: - Safe array subscript

private extension Array {
    subscript(safe index: Int) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}
