import SwiftUI

struct PositionSlotView: View {
    let slot: LineupSlot
    let position: FormationPosition
    let season: Season
    let viewModel: CourtViewModel
    var tokenSize: CGFloat = 62
    @Environment(\.colorScheme) private var colorScheme

    @State private var isTargeted = false

    private var queue: [Player] {
        viewModel.resolvedQueue(for: slot, in: season)
    }

    var body: some View {
        // Starter owns the slot's own footprint; queued-sub labels float OFF to the
        // side (allowsHitTesting false so they don't block drops on neighbors), so
        // they can't stretch the slot downward and overlap the row of starters below.
        ZStack(alignment: .top) {
            if let active = queue.first {
                activeToken(for: active)
            } else {
                emptySlot
            }

            if queue.count > 1 {
                let subs = Array(queue.dropFirst())
                queueSideStack(subs: subs)
                    .offset(x: (tokenSize / 2) + 8, y: 0)
                    .allowsHitTesting(false)
            }
        }
        .dropDestination(for: DraggablePlayer.self) { items, _ in
            guard let dragged = items.first else { return false }
            viewModel.handleDrop(dragged, onto: slot, in: season)
            return true
        } isTargeted: { targeted in
            isTargeted = targeted
        }
    }

    /// Queued-sub labels anchored to the right of the starter token, so they don't
    /// consume vertical space (which would overlap the next row of starters).
    private func queueSideStack(subs: [Player]) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            ForEach(subs) { player in
                queueLabel(for: player)
            }
        }
        .fixedSize()
    }

    // MARK: - Sub-views

    private func activeToken(for player: Player) -> some View {
        VStack(spacing: 3) {
            PlayerPhotoView(player: player, size: tokenSize)
                .overlay(
                    Circle().strokeBorder(
                        isTargeted ? Color.yellow : player.genderColor,
                        lineWidth: 3
                    )
                )
                .overlay(
                    Circle()
                        .strokeBorder(season.secondaryColorAdjusted(for: colorScheme), lineWidth: 1.5)
                        .padding(-2.5)
                )
                .onTapGesture {
                    guard queue.count >= 2 else { return }
                    viewModel.rotate(slot: slot, in: season)
                }

            Text(firstName(of: player))
                .font(.system(size: tokenSize * 0.21, weight: .semibold))
                .foregroundStyle(.white)
                .lineLimit(1)
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(Capsule().fill(Color.black.opacity(0.5)))
        }
        .draggable(DraggablePlayer(playerID: player.id, sourceKey: slot.positionKey))
    }

    private func queueLabel(for player: Player) -> some View {
        Text(firstName(of: player))
            .font(.system(size: 10, weight: .semibold))
            .foregroundStyle(.white)
            .lineLimit(1)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(
                Capsule().fill(player.genderColor.opacity(0.75))
            )
    }

    private var emptySlot: some View {
        VStack(spacing: 4) {
            Circle()
                .strokeBorder(
                    isTargeted ? Color.yellow : Color.white.opacity(0.5),
                    style: StrokeStyle(lineWidth: 2, dash: [5])
                )
                .frame(width: tokenSize, height: tokenSize)
                .background(
                    Circle().fill(isTargeted ? Color.yellow.opacity(0.15) : Color.white.opacity(0.08))
                )

            Text(position.label)
                .font(.system(size: tokenSize * 0.16, weight: .medium))
                .foregroundStyle(.white.opacity(0.7))
        }
    }

    private func firstName(of player: Player) -> String {
        player.name.split(separator: " ").first.map(String.init) ?? player.name
    }
}
