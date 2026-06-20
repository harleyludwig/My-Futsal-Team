import Foundation
import SwiftData
import Observation

@Observable
final class RosterViewModel {
    private let context: ModelContext

    init(context: ModelContext) {
        self.context = context
    }

    func addPlayer(
        name: String, grade: String, gender: String = "Boy", photoData: Data?,
        jerseyNumber: String = "", parentPhone: String = "",
        waiverSigned: Bool = false, gradeCheckStatus: String = "Pending",
        to season: Season
    ) {
        let player = Player(name: name, grade: grade, gender: gender, photoData: photoData)
        player.jerseyNumber = jerseyNumber
        player.parentPhone = parentPhone
        player.waiverSigned = waiverSigned
        player.gradeCheckStatus = gradeCheckStatus
        player.season = season
        if season.players == nil { season.players = [] }
        season.players?.append(player)
        context.insert(player)
    }

    func updatePlayer(_ player: Player, name: String, grade: String, photoData: Data?) {
        player.name = name
        player.grade = grade
        player.photoData = photoData
    }

    func removePlayer(_ player: Player, from season: Season) {
        // Remove from any queue they're in
        (season.lineupSlots ?? []).forEach { slot in
            let ids = slot.playerQueue.split(separator: ",").map(String.init)
            if ids.contains(player.id.uuidString) {
                slot.playerQueue = ids.filter { $0 != player.id.uuidString }.joined(separator: ",")
            }
        }
        season.players?.removeAll { $0.id == player.id }
        context.delete(player)
    }

    func archivedPlayers(context: ModelContext) -> [Player] {
        let descriptor = FetchDescriptor<Player>(
            predicate: #Predicate { $0.isArchived == true },
            sortBy: [SortDescriptor(\Player.name)]
        )
        return (try? context.fetch(descriptor)) ?? []
    }

    func addArchivedPlayer(_ player: Player, to season: Season) {
        // Clear any stale dangling reference in prior seasons' players arrays.
        // Without this the player can end up listed in two seasons' players[] at once,
        // which combined with @Query's reactive filtering caused the UI to hang.
        let descriptor = FetchDescriptor<Season>()
        let allSeasons = (try? context.fetch(descriptor)) ?? []
        for s in allSeasons {
            s.players?.removeAll { $0.id == player.id }
        }
        // Set ONE side of the relationship — SwiftData updates the inverse.
        // Modifying both sides triggered duplicate inverse updates and could deadlock.
        player.isArchived = false
        player.season = season
        try? context.save()
    }

    func endSeason(_ season: Season, newSeasonName: String) {
        // Reset player stats and archive all current players
        (season.players ?? []).forEach {
            $0.totalGoals = 0
            $0.totalSaves = 0
            $0.isArchived = true
        }
        (season.lineupSlots ?? []).forEach { $0.playerQueue = "" }
        season.endDate = Date()
        season.isActive = false

        // Advance grades for all archived players; remove anyone past Grade 8
        let descriptor = FetchDescriptor<Player>(
            predicate: #Predicate { $0.isArchived == true }
        )
        let allArchived = (try? context.fetch(descriptor)) ?? []
        for player in allArchived {
            if let gradeNum = gradeNumber(from: player.grade) {
                if gradeNum >= 8 {
                    context.delete(player)
                } else {
                    player.grade = "Grade \(gradeNum + 1)"
                }
            }
        }

        // Start new season with default formation
        let newSeason = Season(name: newSeasonName)
        context.insert(newSeason)

        newSeason.lineupSlots = []
        for pos in Formation.balanced.positions {
            let slot = LineupSlot(positionKey: pos.key, season: newSeason)
            context.insert(slot)
            newSeason.lineupSlots?.append(slot)
        }

        // Force-flush so the new season's name persists immediately and
        // CloudKit sees a single coherent transaction.
        try? context.save()
    }

    private func gradeNumber(from grade: String) -> Int? {
        let parts = grade.split(separator: " ")
        guard parts.count == 2, parts[0] == "Grade" else { return nil }
        return Int(parts[1])
    }
}
