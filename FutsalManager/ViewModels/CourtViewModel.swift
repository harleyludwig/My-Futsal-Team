import Foundation
import SwiftData
import Observation

/// Tactical-board view model: manages player tokens on the court (queues),
/// drag-and-drop, formation changes, and rotation. No game/score state.
@Observable
final class CourtViewModel {
    private let context: ModelContext

    init(context: ModelContext) {
        self.context = context
    }

    // MARK: - Queue Helpers

    private func queueIDs(in slot: LineupSlot) -> [UUID] {
        guard !slot.playerQueue.isEmpty else { return [] }
        return slot.playerQueue.split(separator: ",").compactMap { UUID(uuidString: String($0)) }
    }

    private func setQueueIDs(_ ids: [UUID], in slot: LineupSlot) {
        slot.playerQueue = ids.map { $0.uuidString }.joined(separator: ",")
    }

    func resolvedQueue(for slot: LineupSlot, in season: Season) -> [Player] {
        let ids = queueIDs(in: slot)
        let players = season.players ?? []
        return ids.compactMap { id in players.first { $0.id == id } }
    }

    private func removePlayerFromAllSlots(_ playerID: UUID, in season: Season) {
        for slot in (season.lineupSlots ?? []) {
            var ids = queueIDs(in: slot)
            if ids.contains(playerID) {
                ids.removeAll { $0 == playerID }
                setQueueIDs(ids, in: slot)
                break
            }
        }
    }

    // MARK: - Court / Bench

    func slot(for positionKey: String, in season: Season) -> LineupSlot? {
        (season.lineupSlots ?? []).first { $0.positionKey == positionKey }
    }

    func courtPlayers(in season: Season) -> [Player] {
        (season.lineupSlots ?? []).compactMap { resolvedQueue(for: $0, in: season).first }
    }

    func benchPlayers(in season: Season) -> [Player] {
        let activeIDs = Set(courtPlayers(in: season).map { $0.id })
        return (season.players ?? []).filter {
            !$0.isArchived &&
            !activeIDs.contains($0.id) &&
            $0.gradeCheckStatus != "Ineligible"
        }
    }

    func ineligiblePlayers(in season: Season) -> [Player] {
        let activeIDs = Set(courtPlayers(in: season).map { $0.id })
        return (season.players ?? []).filter {
            !$0.isArchived &&
            !activeIDs.contains($0.id) &&
            $0.gradeCheckStatus == "Ineligible"
        }
    }

    /// IDs of players sitting in queue position 2 or 3 (visible on bench but already queued).
    func queuedButNotActiveIDs(in season: Season) -> Set<UUID> {
        var ids = Set<UUID>()
        for slot in (season.lineupSlots ?? []) {
            let q = queueIDs(in: slot)
            if q.count >= 2 { ids.insert(q[1]) }
            if q.count >= 3 { ids.insert(q[2]) }
        }
        return ids
    }

    // MARK: - Drag & Drop

    func handleDrop(_ dragged: DraggablePlayer, onto targetSlot: LineupSlot, in season: Season) {
        guard let player = (season.players ?? []).first(where: { $0.id == dragged.playerID }) else { return }

        removePlayerFromAllSlots(player.id, in: season)

        var ids = queueIDs(in: targetSlot)
        guard !ids.contains(player.id) else { return }

        if ids.count < 3 {
            ids.append(player.id)
            setQueueIDs(ids, in: targetSlot)
        } else {
            // Full queue: new player goes to #1, shift others, bump #3 to bench.
            setQueueIDs([player.id, ids[0], ids[1]], in: targetSlot)
        }
    }

    func handleDropToBench(_ dragged: DraggablePlayer, in season: Season) {
        removePlayerFromAllSlots(dragged.playerID, in: season)
    }

    // MARK: - Rotate

    func rotate(slot: LineupSlot, in season: Season) {
        var ids = queueIDs(in: slot)
        guard ids.count >= 2 else { return }
        let first = ids.removeFirst()
        ids.append(first)
        setQueueIDs(ids, in: slot)
    }

    // MARK: - Clear Court

    func clearCourt(in season: Season) {
        (season.lineupSlots ?? []).forEach { $0.playerQueue = "" }
    }

    // MARK: - Formation Change

    func changeFormation(to formation: Formation, in season: Season) {
        (season.lineupSlots ?? []).forEach { context.delete($0) }
        season.lineupSlots = []

        for pos in formation.positions {
            let slot = LineupSlot(positionKey: pos.key, season: season)
            context.insert(slot)
            season.lineupSlots?.append(slot)
        }
        season.selectedFormation = formation.name
    }
}
