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
    ///
    /// Idempotent — a second call on the same already-completed game is a no-op.
    /// Stat attribution uses player UUIDs so that renaming a player later still
    /// allows correct stat reversal on game deletion.
    func finalizeGame(
        _ game: Game,
        ourScore: Int,
        opponentScore: Int,
        goals: [(scorer: Player?, assist: Player?)],
        goalies: [(player: Player, saves: Int)],
        in season: Season
    ) {
        // Idempotency guard — protects against rapid-double-tap on Save where
        // dismiss() is async and the action closure could fire twice.
        guard game.status != "completed" else { return }

        game.ourScore = ourScore
        game.opponentScore = opponentScore
        game.status = "completed"

        // Goals + assists
        for entry in goals {
            let goal = GoalEvent(
                isOurGoal: true,
                scorerName: entry.scorer?.name,
                assistName: entry.assist?.name,
                scorerID: entry.scorer?.id,
                assistID: entry.assist?.id
            )
            goal.timestamp = game.date
            goal.game = game
            context.insert(goal)
            if game.goals == nil { game.goals = [] }
            game.goals?.append(goal)

            if let s = entry.scorer {
                s.totalGoals += 1
            }
            if let a = entry.assist {
                a.totalAssists += 1
            }
        }

        // Goalies
        for entry in goalies {
            let app = GoalieAppearance(
                goalieName: entry.player.name,
                saves: entry.saves,
                goalieID: entry.player.id
            )
            app.game = game
            context.insert(app)
            if game.goalieAppearances == nil { game.goalieAppearances = [] }
            game.goalieAppearances?.append(app)

            entry.player.totalSaves += entry.saves
        }

        try? context.save()
    }

    /// Remove a game and reverse its stat contributions.
    /// Stat reversal uses the player UUID stored on each event so renamed
    /// players still get the correct decrement.
    func deleteGame(_ game: Game, in season: Season) {
        let players = season.players ?? []
        func player(forID id: UUID?, name: String?) -> Player? {
            // Prefer ID — survives renames and is unambiguous when two
            // players share a name. Fall back to name for legacy events
            // that pre-date the ID column.
            if let id, let p = players.first(where: { $0.id == id }) { return p }
            if let name, let p = players.first(where: { $0.name == name }) { return p }
            return nil
        }

        for goal in (game.goals ?? []) {
            if let p = player(forID: goal.scorerID, name: goal.scorerName) {
                p.totalGoals = max(0, p.totalGoals - 1)
            }
            if let p = player(forID: goal.assistID, name: goal.assistName) {
                p.totalAssists = max(0, p.totalAssists - 1)
            }
        }
        for app in (game.goalieAppearances ?? []) {
            if let p = player(forID: app.goalieID, name: app.goalieName) {
                p.totalSaves = max(0, p.totalSaves - app.saves)
            }
        }
        season.games?.removeAll { $0.id == game.id }
        context.delete(game)
        try? context.save()
    }
}
