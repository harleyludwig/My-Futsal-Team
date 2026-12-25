import SwiftUI
import SwiftData

struct RosterView: View {
    let season: Season
    @Environment(\.modelContext) private var context

    @State private var showAddPlayer = false
    @State private var editingPlayer: Player?
    @State private var showArchived = false

    private var activePlayers: [Player] {
        (season.players ?? [])
            .filter { !$0.isArchived }
            .sorted {
                if $0.sortOrder != $1.sortOrder { return $0.sortOrder < $1.sortOrder }
                return $0.name < $1.name
            }
    }

    private func applyReorder(movingIDs: [UUID], before targetID: UUID?) {
        var ordered = activePlayers
        let moving = Set(movingIDs)
        var moved: [Player] = []
        moved.reserveCapacity(moving.count)
        ordered.removeAll { player in
            guard moving.contains(player.id) else { return false }
            moved.append(player)
            return true
        }
        if let targetID, let idx = ordered.firstIndex(where: { $0.id == targetID }) {
            ordered.insert(contentsOf: moved, at: idx)
        } else {
            ordered.append(contentsOf: moved)
        }
        for (index, player) in ordered.enumerated() {
            player.sortOrder = index
        }
        try? context.save()
    }

    /// Maps player ID → medal rank (1, 2, 3) for top goal scorers.
    private var goalLeaderRanks: [UUID: Int] {
        let leaders = activePlayers
            .filter { $0.totalGoals > 0 }
            .sorted { $0.totalGoals > $1.totalGoals }
        var ranks: [UUID: Int] = [:]
        var lastGoals = -1
        var lastRank = 0
        for (idx, player) in leaders.enumerated() {
            let rank = player.totalGoals == lastGoals ? lastRank : idx + 1
            if rank <= 3 { ranks[player.id] = rank }
            lastGoals = player.totalGoals
            lastRank = rank
        }
        return ranks
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    if activePlayers.isEmpty {
                        EmptyStateView(
                            icon: "person.3",
                            title: "No Players Yet",
                            subtitle: "Tap + to add players to your roster."
                        )
                        .listRowBackground(Color.clear)
                    } else {
                        playerRows
                    }
                } header: {
                    HStack {
                        Text("Players (\(activePlayers.count))")
                        Spacer()
                        if season.isCoed {
                            let girls = activePlayers.filter { $0.gender == "Girl" }.count
                            let boys  = activePlayers.filter { $0.gender == "Boy" }.count
                            HStack(spacing: 8) {
                                Label("\(girls)F", systemImage: "person.fill").foregroundStyle(.pink)
                                Label("\(boys)M", systemImage: "person.fill").foregroundStyle(.blue)
                            }
                            .font(.caption)
                        }
                    }
                }
            }
            .reorderPlayersIfAvailable { movingIDs, targetID in
                applyReorder(movingIDs: movingIDs, before: targetID)
            }
            .navigationTitle("Roster")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button { showArchived = true } label: {
                        Label("Archived", systemImage: "archivebox")
                    }
                }
                if #available(iOS 27.0, *) {
                    ToolbarItem(placement: .topBarPinnedTrailing) {
                        Button { showAddPlayer = true } label: {
                            Image(systemName: "plus")
                        }
                    }
                } else {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button { showAddPlayer = true } label: {
                            Image(systemName: "plus")
                        }
                    }
                }
            }
            .sheet(isPresented: $showAddPlayer) {
                PlayerDetailView(season: season)
            }
            .sheet(item: $editingPlayer) { player in
                PlayerDetailView(season: season, editingPlayer: player)
            }
            .navigationDestination(isPresented: $showArchived) {
                ArchivedPlayersView(season: season)
            }
        }
    }

    @ViewBuilder
    private var playerRows: some View {
        if #available(iOS 27.0, *) {
            ForEach(activePlayers) { player in
                playerRow(for: player)
            }
            .reorderable()
        } else {
            ForEach(activePlayers) { player in
                playerRow(for: player)
            }
        }
    }

    @ViewBuilder
    private func playerRow(for player: Player) -> some View {
        Button { editingPlayer = player } label: {
            PlayerRowView(
                player: player,
                season: season,
                goalRank: goalLeaderRanks[player.id]
            )
        }
        .buttonStyle(.plain)
        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
            Button(role: .destructive) {
                RosterViewModel(context: context).removePlayer(player, from: season)
            } label: {
                Label("Remove", systemImage: "trash")
            }
        }
    }
}

private extension View {
    /// Wires up `.reorderContainer(for: Player.self, itemID: \.id)` on iOS 27+.
    @ViewBuilder
    func reorderPlayersIfAvailable(onReorder: @escaping (_ movingIDs: [UUID], _ before: UUID?) -> Void) -> some View {
        if #available(iOS 27.0, *) {
            self.reorderContainer(for: Player.self, itemID: \.id) { difference in
                let targetID: UUID? = {
                    switch difference.destination.position {
                    case .before(let id): return id
                    case .end: return nil
                    }
                }()
                onReorder(difference.sources, targetID)
            }
        } else {
            self
        }
    }
}
