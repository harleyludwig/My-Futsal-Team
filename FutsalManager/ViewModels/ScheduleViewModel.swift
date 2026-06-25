import Foundation
import SwiftData
import Observation

/// Owns Schedule lifecycle: creating upcoming games, finalizing them with results.
@Observable
final class ScheduleViewModel {
    private let context: ModelContext

    init(context: ModelContext) {
        self.context = context
    }

    /// Insert a new game with status = "scheduled".
    @discardableResult
    func addScheduledGame(
        opponent: String,
        date: Date,
        location: String,
        in season: Season
    ) -> Game {
        let game = Game()
        game.opponentName = opponent.isEmpty ? "Opponent" : opponent
        game.date = date
        game.location = location
        game.status = "scheduled"
        game.ourScore = 0
        game.opponentScore = 0
        game.season = season
        if season.games == nil { season.games = [] }
        season.games?.append(game)
        context.insert(game)
        try? context.save()
        return game
    }

    /// Convert a scheduled game into a completed one with results.
    /// Adds GoalEvent and GoalieAppearance records, bumps player stats.
    /// `goals` is one entry per goal scored — both the scorer and (optional) assist names.
    func finalizeGame(
        _ game: Game,
        ourScore: Int,
        opponentScore: Int,
        goals: [(scorer: String?, assist: String?)],
        goalies: [(name: String, saves: Int)],
        in season: Season
    ) {
        game.ourScore = ourScore
        game.opponentScore = opponentScore
        game.status = "completed"

        // Goals + assists
        for entry in goals {
            let goal = GoalEvent(isOurGoal: true,
                                 scorerName: entry.scorer,
                                 assistName: entry.assist)
            goal.timestamp = game.date
            goal.game = game
            context.insert(goal)
            if game.goals == nil { game.goals = [] }
            game.goals?.append(goal)

            if let s = entry.scorer,
               let p = (season.players ?? []).first(where: { $0.name == s }) {
                p.totalGoals += 1
            }
            if let a = entry.assist,
               let p = (season.players ?? []).first(where: { $0.name == a }) {
                p.totalAssists += 1
            }
        }

        // Goalies
        for entry in goalies where !entry.name.isEmpty {
            let app = GoalieAppearance(goalieName: entry.name, saves: entry.saves)
            app.game = game
            context.insert(app)
            if game.goalieAppearances == nil { game.goalieAppearances = [] }
            game.goalieAppearances?.append(app)

            if let p = (season.players ?? []).first(where: { $0.name == entry.name }) {
                p.totalSaves += entry.saves
            }
        }

        try? context.save()
    }

    /// Remove a game and reverse its stat contributions.
    func deleteGame(_ game: Game, in season: Season) {
        for goal in (game.goals ?? []) {
            if let s = goal.scorerName,
               let p = (season.players ?? []).first(where: { $0.name == s }) {
                p.totalGoals = max(0, p.totalGoals - 1)
            }
            if let a = goal.assistName,
               let p = (season.players ?? []).first(where: { $0.name == a }) {
                p.totalAssists = max(0, p.totalAssists - 1)
            }
        }
        for app in (game.goalieAppearances ?? []) {
            if let p = (season.players ?? []).first(where: { $0.name == app.goalieName }) {
                p.totalSaves = max(0, p.totalSaves - app.saves)
            }
        }
        season.games?.removeAll { $0.id == game.id }
        context.delete(game)
        try? context.save()
    }
}
