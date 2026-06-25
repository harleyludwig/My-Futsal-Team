import Foundation
import SwiftData
import Observation

@Observable
final class RosterViewModel {
    private let context: ModelContext

    init(context: ModelContext) {
        self.context = context
    }

    /// Insert a new player into the active season. Also creates a
    /// FormCompletion record for each existing FormTemplate so the player's
    /// form status is immediately editable from the player detail screen.
    func addPlayer(
        name: String,
        trackingValue: Int,
        gender: String,
        photoData: Data?,
        jerseyNumber: String = "",
        parentPhone: String = "",
        to season: Season
    ) {
        let player = Player(
            name: name,
            trackingValue: trackingValue,
            gender: gender,
            photoData: photoData
        )
        player.jerseyNumber = jerseyNumber
        player.parentPhone = parentPhone
        player.season = season
        if season.players == nil { season.players = [] }
        season.players?.append(player)
        context.insert(player)

        // Eagerly create FormCompletion records for every existing FormTemplate.
        for template in (season.formTemplates ?? []) {
            let completion = FormCompletion(isSigned: false)
            completion.template = template
            completion.player = player
            context.insert(completion)
        }
    }

    func removePlayer(_ player: Player, from season: Season) {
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
        // Explicitly clear stale references in prior seasons' players[] arrays —
        // setting only one side of the inverse relationship avoided a SwiftData
        // deadlock that hung the UI when @Query observers re-fired mid-transaction.
        let descriptor = FetchDescriptor<Season>()
        let allSeasons = (try? context.fetch(descriptor)) ?? []
        for s in allSeasons {
            s.players?.removeAll { $0.id == player.id }
        }
        player.isArchived = false
        player.season = season
        try? context.save()
    }

    /// Roll over to a new season, keeping the same team. Players are archived,
    /// stats reset, and trackingValue advances according to the current season's mode.
    /// Players who exceed the upper bound are deleted.
    func endSeasonSameTeam(_ season: Season, newSeasonName: String) {
        let mode = season.trackingMode
        let upperBound = season.trackingBounds.upperBound

        (season.players ?? []).forEach {
            $0.totalGoals = 0
            $0.totalAssists = 0
            $0.totalSaves = 0
            $0.isArchived = true
            // Reset form completions — a new season is a new set of paperwork
            for c in ($0.formCompletions ?? []) {
                c.isSigned = false
                c.signedAt = nil
            }
        }
        (season.lineupSlots ?? []).forEach { $0.playerQueue = "" }
        season.endDate = Date()
        season.isActive = false

        // Advance archived players' trackingValue (BirthYear doesn't change).
        let descriptor = FetchDescriptor<Player>(predicate: #Predicate { $0.isArchived == true })
        let allArchived = (try? context.fetch(descriptor)) ?? []
        for player in allArchived {
            if mode == "BirthYear" {
                continue   // birth year is permanent
            }
            let newValue = player.trackingValue + 1
            if newValue > upperBound {
                context.delete(player)
            } else {
                player.trackingValue = newValue
            }
        }

        // Create new season carrying forward team identity, colors, and form templates.
        let newSeason = Season(name: newSeasonName)
        newSeason.teamName = season.teamName
        newSeason.teamType = season.teamType
        newSeason.trackingMode = season.trackingMode
        newSeason.primaryColorHex = season.primaryColorHex
        newSeason.secondaryColorHex = season.secondaryColorHex
        newSeason.logoData = season.logoData
        newSeason.imageMode = season.imageMode
        newSeason.emojiSymbol = season.emojiSymbol
        newSeason.onboardingComplete = true
        context.insert(newSeason)

        newSeason.lineupSlots = []
        for pos in Formation.balanced.positions {
            let slot = LineupSlot(positionKey: pos.key, season: newSeason)
            context.insert(slot)
            newSeason.lineupSlots?.append(slot)
        }

        // Copy form templates (so paperwork carries season-to-season).
        newSeason.formTemplates = []
        for old in (season.formTemplates ?? []) {
            let copy = FormTemplate(name: old.name, sortOrder: old.sortOrder)
            copy.season = newSeason
            newSeason.formTemplates?.append(copy)
            context.insert(copy)
        }

        try? context.save()
    }

    /// Wipe everything and create a fresh, not-yet-onboarded Season so
    /// ContentView routes the user back into OnboardingView.
    func startNewTeam() {
        // Delete every season — cascading rules clean up the rest.
        let descriptor = FetchDescriptor<Season>()
        let allSeasons = (try? context.fetch(descriptor)) ?? []
        for s in allSeasons {
            context.delete(s)
        }
        // Also delete any orphan archived players from previous seasons.
        let playerDescriptor = FetchDescriptor<Player>()
        let allPlayers = (try? context.fetch(playerDescriptor)) ?? []
        for p in allPlayers {
            context.delete(p)
        }
        // Create an empty placeholder Season that OnboardingView will fill in.
        let placeholder = Season(name: "")
        placeholder.onboardingComplete = false
        context.insert(placeholder)
        try? context.save()
    }
}
