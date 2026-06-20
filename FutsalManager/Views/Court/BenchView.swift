import SwiftUI

struct BenchView: View {
    let season: Season
    let viewModel: CourtViewModel
    var tokenSize: CGFloat = 40

    @State private var isTargeted = false

    private var benchPlayers: [Player] {
        viewModel.benchPlayers(in: season)
    }

    private var ineligiblePlayers: [Player] {
        viewModel.ineligiblePlayers(in: season)
    }

    private var queuedIDs: Set<UUID> {
        viewModel.queuedButNotActiveIDs(in: season)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Subs")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                Spacer()
                if !ineligiblePlayers.isEmpty {
                    HStack(spacing: 4) {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(.red)
                        Text("\(ineligiblePlayers.count) ineligible")
                            .foregroundStyle(.red)
                    }
                    .font(.caption)
                }
                Text("\(benchPlayers.count)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 12)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    if benchPlayers.isEmpty {
                        Text("No subs — add players in the Roster tab")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .padding(.horizontal, 12)
                    } else {
                        ForEach(benchPlayers) { player in
                            PlayerTokenView(
                                player: player,
                                sourceKey: nil,
                                isOnCourt: false,
                                isQueued: queuedIDs.contains(player.id),
                                benchTokenSize: tokenSize,
                                secondaryColor: season.secondaryColor
                            )
                        }
                    }
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 4)
            }
        }
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(isTargeted ? season.primaryColor.opacity(0.12) : Color(.systemBackground))
                .shadow(color: .black.opacity(0.06), radius: 4, y: -2)
        )
        .dropDestination(for: DraggablePlayer.self) { items, _ in
            guard let dragged = items.first else { return false }
            viewModel.handleDropToBench(dragged, in: season)
            return true
        } isTargeted: { targeted in
            isTargeted = targeted
        }
    }
}
