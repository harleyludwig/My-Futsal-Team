import SwiftUI
import SwiftData

/// Per-game lineup planner used as the detail pane for a selected game in the Schedule tab
/// when the device is half-open. Lets the coach override the season formation for this game
/// and set which player starts at each position via tap-to-select then tap-to-place.
struct GameLineupPanel: View {
    let game: Game
    let season: Season

    @Environment(\.modelContext) private var context
    @Environment(\.colorScheme) private var colorScheme

    @State private var selectedBenchPlayerID: UUID?

    private var effectiveFormation: Formation {
        Formation.named(game.effectiveFormationName(seasonDefault: season.selectedFormation))
    }

    private var lineup: [String: UUID] { game.plannedLineup }

    /// Players who are NOT already on the planned lineup.
    private var benchPlayers: [Player] {
        let placedIDs = Set(lineup.values)
        return (season.players ?? [])
            .filter { !$0.isArchived && !placedIDs.contains($0.id) }
            .sorted {
                if $0.sortOrder != $1.sortOrder { return $0.sortOrder < $1.sortOrder }
                return $0.name < $1.name
            }
    }

    var body: some View {
        VStack(spacing: 10) {
            header
                .padding(.horizontal, 16)
                .padding(.top, 16)

            formationPicker
                .padding(.horizontal, 16)

            GeometryReader { geo in
                let pitchH = geo.size.height
                let pitchW = min(geo.size.width - 32, pitchH * 0.65)

                HStack(spacing: 0) {
                    Spacer(minLength: 0)
                    ZStack {
                        CourtFieldView()

                        ForEach(effectiveFormation.positions) { pos in
                            positionSlot(
                                pos: pos,
                                tokenSize: 56
                            )
                            .position(x: pos.unitX * pitchW, y: pos.unitY * pitchH)
                        }
                    }
                    .frame(width: pitchW, height: pitchH)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .shadow(color: .black.opacity(0.12), radius: 6, y: 3)
                    Spacer(minLength: 0)
                }
            }
            .padding(.horizontal, 16)

            benchStrip
                .padding(.horizontal, 16)
                .padding(.bottom, 12)
        }
    }

    // MARK: - Header

    private var header: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack {
                Text(game.opponentName.isEmpty ? "Game" : "vs \(game.opponentName)")
                    .font(.title3.bold())
                Spacer()
                if lineup.count == effectiveFormation.positions.count {
                    Label("Set", systemImage: "checkmark.circle.fill")
                        .labelStyle(.titleAndIcon)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.green)
                } else {
                    Text("\(lineup.count) / \(effectiveFormation.positions.count) filled")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            Text(selectedBenchPlayerID == nil
                 ? "Tap a player below, then tap a position."
                 : "Tap a position to place.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    // MARK: - Formation picker

    private var formationPicker: some View {
        HStack(spacing: 8) {
            ForEach(Formation.all) { formation in
                Button {
                    game.plannedFormation = formation.name
                    // Drop any placements that aren't in the new formation
                    let newKeys = Set(formation.positions.map { $0.key })
                    var current = game.plannedLineup
                    current = current.filter { newKeys.contains($0.key) }
                    game.plannedLineup = current
                    try? context.save()
                } label: {
                    Text(formation.name)
                        .font(.caption.weight(.semibold))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(
                            Capsule().fill(
                                effectiveFormation.name == formation.name
                                    ? Color.accentColor
                                    : Color(.tertiarySystemBackground)
                            )
                        )
                        .foregroundStyle(
                            effectiveFormation.name == formation.name ? .white : .primary
                        )
                }
                .buttonStyle(.plain)
            }
            Spacer()
        }
    }

    // MARK: - Position slot

    @ViewBuilder
    private func positionSlot(pos: FormationPosition, tokenSize: CGFloat) -> some View {
        let placedPlayer = lineup[pos.key].flatMap { id in
            (season.players ?? []).first { $0.id == id }
        }

        Button {
            if let selID = selectedBenchPlayerID {
                place(playerID: selID, atPositionKey: pos.key)
                selectedBenchPlayerID = nil
            } else if let placed = placedPlayer {
                // Tap a filled slot with no selection → remove that player back to bench
                var l = lineup
                l.removeValue(forKey: pos.key)
                game.plannedLineup = l
                try? context.save()
                selectedBenchPlayerID = placed.id
            }
        } label: {
            VStack(spacing: 3) {
                if let player = placedPlayer {
                    PlayerPhotoView(player: player, size: tokenSize)
                        .overlay(Circle().strokeBorder(player.genderColor, lineWidth: 3))
                    Text(firstName(of: player))
                        .font(.system(size: tokenSize * 0.22, weight: .semibold))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Capsule().fill(Color.black.opacity(0.5)))
                } else {
                    Circle()
                        .strokeBorder(
                            selectedBenchPlayerID != nil
                                ? Color.yellow
                                : Color.white.opacity(0.6),
                            style: StrokeStyle(
                                lineWidth: selectedBenchPlayerID != nil ? 3 : 2,
                                dash: selectedBenchPlayerID != nil ? [] : [5]
                            )
                        )
                        .background(
                            Circle().fill(
                                selectedBenchPlayerID != nil
                                    ? Color.yellow.opacity(0.25)
                                    : Color.white.opacity(0.08)
                            )
                        )
                        .frame(width: tokenSize, height: tokenSize)
                    Text(pos.label)
                        .font(.system(size: tokenSize * 0.18, weight: .medium))
                        .foregroundStyle(.white.opacity(0.75))
                }
            }
        }
        .buttonStyle(.plain)
    }

    // MARK: - Bench strip

    private var benchStrip: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("Bench")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                Spacer()
                Text("\(benchPlayers.count)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 12)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    if benchPlayers.isEmpty {
                        Text("Everyone's on the pitch.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .padding(.horizontal, 12)
                    } else {
                        ForEach(benchPlayers) { player in
                            Button {
                                selectedBenchPlayerID =
                                    (selectedBenchPlayerID == player.id) ? nil : player.id
                            } label: {
                                VStack(spacing: 4) {
                                    PlayerPhotoView(player: player, size: 48)
                                        .overlay(
                                            Circle().strokeBorder(
                                                selectedBenchPlayerID == player.id
                                                    ? Color.yellow
                                                    : player.genderColor,
                                                lineWidth: selectedBenchPlayerID == player.id ? 4 : 2
                                            )
                                        )
                                    Text(firstName(of: player))
                                        .font(.caption.weight(.semibold))
                                        .lineLimit(1)
                                        .foregroundStyle(.primary)
                                }
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
            }
        }
        .padding(.vertical, 6)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(.systemBackground))
                .shadow(color: .black.opacity(0.06), radius: 4, y: -2)
        )
    }

    // MARK: - Mutations

    private func place(playerID: UUID, atPositionKey key: String) {
        var current = lineup
        // Remove this player from any existing slot (prevent dupes)
        for (k, v) in current where v == playerID { current.removeValue(forKey: k) }
        current[key] = playerID
        game.plannedLineup = current
        try? context.save()
    }

    private func firstName(of player: Player) -> String {
        player.name.split(separator: " ").first.map(String.init) ?? player.name
    }
}
