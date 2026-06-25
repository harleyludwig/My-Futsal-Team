import SwiftUI
import SwiftData

struct ArchivedPlayersView: View {
    let season: Season
    @Environment(\.modelContext) private var context

    // Local state instead of @Query — avoids the reactive refetch that was
    // hanging the UI when SwiftData migrated/synced archived Player records
    // on first access. We manage the list manually and remove a player from
    // it the moment the user adds them back to the roster.
    @State private var archivedPlayers: [Player] = []
    @State private var isLoaded = false

    var body: some View {
        Group {
            if !isLoaded {
                ProgressView("Loading archived players…")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if archivedPlayers.isEmpty {
                EmptyStateView(
                    icon: "archivebox",
                    title: "No Archived Players",
                    subtitle: "Players from past seasons will appear here."
                )
            } else {
                List(archivedPlayers) { player in
                    HStack {
                        PlayerRowView(player: player, season: season)
                        Button("Add to Roster") {
                            addToRoster(player)
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.small)
                    }
                }
            }
        }
        .navigationTitle("Archived Players")
        .navigationBarTitleDisplayMode(.inline)
        .task { await loadArchived() }
    }

    @MainActor
    private func loadArchived() async {
        let descriptor = FetchDescriptor<Player>(
            predicate: #Predicate { $0.isArchived == true },
            sortBy: [SortDescriptor(\Player.name)]
        )
        archivedPlayers = (try? context.fetch(descriptor)) ?? []
        isLoaded = true
    }

    private func addToRoster(_ player: Player) {
        // Remove from local list immediately for responsive UI.
        archivedPlayers.removeAll { $0.id == player.id }
        // Then mutate the model graph and save.
        RosterViewModel(context: context).addArchivedPlayer(player, to: season)
    }
}
