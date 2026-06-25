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

    /// Restore an archived player into the given season. Also reconciles
    /// the player's FormCompletions to the new season's templates: stale
    /// completions (pointing to old-season templates) are deleted, and any
    /// new-season templates missing a completion get one created.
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

        reconcileFormCompletions(for: player, against: season)

        try? context.save()
    }

    /// Roll over to a new season, keeping the same team. Players are NOT
    /// archived — they're advanced (trackingValue += 1 for Grade/Age modes;
    /// no change for BirthYear) and assigned to the new season. Players who
    /// exceed the upper bound (e.g. Grade 13) are removed permanently.
    ///
    /// Carries forward team identity, colors, logo, selected formation, and
    /// form templates (with fresh UUIDs); existing form completions are
    /// reconciled against the new templates so each player keeps an unsigned
    /// completion record per form.
    func endSeasonSameTeam(_ season: Season, newSeasonName: String) {
        let mode = season.trackingMode
        let upperBound = season.trackingBounds.upperBound

        // 1. Build the new season, copying identity from the old.
        let newSeason = Season(name: newSeasonName)
        newSeason.teamName = season.teamName
        newSeason.teamType = season.teamType
        newSeason.trackingMode = season.trackingMode
        newSeason.primaryColorHex = season.primaryColorHex
        newSeason.secondaryColorHex = season.secondaryColorHex
        newSeason.logoData = season.logoData
        newSeason.imageMode = season.imageMode
        newSeason.emojiSymbol = season.emojiSymbol
        newSeason.selectedFormation = season.selectedFormation    // #4 carry formation
        newSeason.onboardingComplete = true
        context.insert(newSeason)

        // 2. Seed lineup slots matching the carried-forward formation.
        let formation = Formation.named(season.selectedFormation)
        newSeason.lineupSlots = []
        for pos in formation.positions {
            let slot = LineupSlot(positionKey: pos.key, season: newSeason)
            context.insert(slot)
            newSeason.lineupSlots?.append(slot)
        }

        // 3. Copy form templates with fresh UUIDs.
        newSeason.formTemplates = []
        for old in (season.formTemplates ?? []) {
            let copy = FormTemplate(name: old.name, sortOrder: old.sortOrder)
            copy.season = newSeason
            newSeason.formTemplates?.append(copy)
            context.insert(copy)
        }

        // 4. Roll each non-archived player forward into the new season.
        let currentPlayers = (season.players ?? []).filter { !$0.isArchived }
        for player in currentPlayers {
            // Reset season-specific stats
            player.totalGoals = 0
            player.totalAssists = 0
            player.totalSaves = 0

            // Advance trackingValue per mode
            if mode != "BirthYear" {
                let newValue = player.trackingValue + 1
                if newValue > upperBound {
                    // Aged out — remove permanently.
                    context.delete(player)
                    continue
                }
                player.trackingValue = newValue
            }

            // Move to new season
            season.players?.removeAll { $0.id == player.id }
            player.season = newSeason
            if newSeason.players == nil { newSeason.players = [] }
            newSeason.players?.append(player)

            // Reconcile form completions to the new season's fresh templates
            reconcileFormCompletions(for: player, against: newSeason)
        }

        // 5. Wipe lineup queues + deactivate the old season (kept for history,
        //    but no longer the active context).
        (season.lineupSlots ?? []).forEach { $0.playerQueue = "" }
        season.endDate = Date()
        season.isActive = false

        try? context.save()
    }

    /// Wipe everything and create a fresh, not-yet-onboarded Season so
    /// ContentView routes the user back into OnboardingView.
    func startNewTeam() {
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

    // MARK: - Form completion reconciliation

    /// Make `player.formCompletions` exactly match the templates of `season`:
    /// - Delete any completion whose template doesn't belong to this season
    /// - Create an unsigned completion for any template that doesn't have one yet
    ///
    /// Called when a player joins a new season (archive restore, season rollover)
    /// so the Forms section in PlayerDetail shows the right toggles and
    /// PlayerRowView's count badge reflects the active templates.
    private func reconcileFormCompletions(for player: Player, against season: Season) {
        let activeTemplateIDs = Set((season.formTemplates ?? []).map(\.id))
        let completions = player.formCompletions ?? []

        // Prune stale completions (orphaned or from a prior season)
        for c in completions {
            let belongs = c.template.map { activeTemplateIDs.contains($0.id) } ?? false
            if !belongs {
                context.delete(c)
            }
        }

        // Seed missing completions
        for template in (season.formTemplates ?? []) {
            let already = (player.formCompletions ?? []).contains { c in
                c.template?.id == template.id
            }
            if !already {
                let c = FormCompletion(isSigned: false)
                c.template = template
                c.player = player
                context.insert(c)
            }
        }
    }
}
