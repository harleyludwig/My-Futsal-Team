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
            .sorted { $0.name < $1.name }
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
                        ForEach(activePlayers) { player in
                            PlayerRowView(
                                player: player,
                                season: season,
                                goalRank: goalLeaderRanks[player.id]
                            )
                            .contentShape(Rectangle())
                            .onTapGesture { editingPlayer = player }
                            .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                Button(role: .destructive) {
                                    RosterViewModel(context: context).removePlayer(player, from: season)
                                } label: {
                                    Label("Remove", systemImage: "trash")
                                }
                            }
                        }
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
            .navigationTitle("Roster")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button { showArchived = true } label: {
                        Label("Archived", systemImage: "archivebox")
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showAddPlayer = true } label: {
                        Image(systemName: "plus")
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
}
