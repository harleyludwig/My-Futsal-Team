import SwiftUI
import SwiftData

/// Read-only recap of a selected upcoming game's planned lineup. Edit the lineup in the Court
/// tab; edit the game's date/opponent/location via the "Edit Game" button.
struct GameLineupPanel: View {
    let game: Game
    let season: Season
    var onEditGame: (() -> Void)? = nil
    var onCompleteGame: (() -> Void)? = nil

    private var effectiveFormation: Formation {
        Formation.named(game.effectiveFormationName(seasonDefault: season.selectedFormation))
    }

    private var lineup: [String: UUID] { game.plannedLineup }

    var body: some View {
        VStack(spacing: 10) {
            header
                .padding(.horizontal, 16)
                .padding(.top, 16)

            formationRow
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

            Text("Set the lineup in the Court tab.")
                .font(.caption)
                .foregroundStyle(.tertiary)
                .padding(.bottom, 12)
        }
    }

    // MARK: - Header

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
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
            HStack(spacing: 10) {
                if let onEditGame {
                    Button {
                        onEditGame()
                    } label: {
                        Label("Edit Game", systemImage: "square.and.pencil")
                            .font(.caption.weight(.semibold))
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                }
                if let onCompleteGame {
                    Button {
                        onCompleteGame()
                    } label: {
                        Label("Complete Game", systemImage: "flag.checkered")
                            .font(.caption.weight(.semibold))
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.small)
                }
                Spacer()
            }
        }
    }

    // MARK: - Formation chip (read-only)

    private var formationRow: some View {
        HStack(spacing: 8) {
            Label(effectiveFormation.name, systemImage: "square.grid.2x2")
                .font(.caption.weight(.semibold))
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(Capsule().fill(Color.accentColor.opacity(0.15)))
                .foregroundStyle(Color.accentColor)
            Spacer()
        }
    }

    // MARK: - Position slot (read-only)

    @ViewBuilder
    private func positionSlot(pos: FormationPosition, tokenSize: CGFloat) -> some View {
        let placedPlayer = lineup[pos.key].flatMap { id in
            (season.players ?? []).first { $0.id == id }
        }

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
                        Color.white.opacity(0.6),
                        style: StrokeStyle(lineWidth: 2, dash: [5])
                    )
                    .background(Circle().fill(Color.white.opacity(0.08)))
                    .frame(width: tokenSize, height: tokenSize)
                Text(pos.label)
                    .font(.system(size: tokenSize * 0.18, weight: .medium))
                    .foregroundStyle(.white.opacity(0.75))
            }
        }
    }

    private func firstName(of player: Player) -> String {
        player.name.split(separator: " ").first.map(String.init) ?? player.name
    }
}
