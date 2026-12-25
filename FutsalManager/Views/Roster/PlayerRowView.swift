import SwiftUI

struct PlayerRowView: View {
    let player: Player
    let season: Season
    var goalRank: Int? = nil   // 1, 2, or 3 for medal display

    private var formProgress: (signed: Int, total: Int) {
        let signed = (player.formCompletions ?? []).filter { $0.isSigned }.count
        let total  = (player.formCompletions ?? []).count
        return (signed, total)
    }

    var body: some View {
        HStack(spacing: 12) {
            // Photo
            PlayerPhotoView(player: player, size: 44)
                .overlay(Circle().strokeBorder(borderColor, lineWidth: 2))

            // Name / Tracking value
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 4) {
                    if let rank = goalRank {
                        Text(medalEmoji(rank))
                            .font(.system(size: 14))
                    }
                    Text(player.name)
                        .font(.body.weight(.medium))
                        .lineLimit(1)
                        .truncationMode(.tail)
                }
                HStack(spacing: 6) {
                    Text(season.formatTrackingValue(player.trackingValue))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                    if !player.jerseyNumber.isEmpty {
                        Text("#\(player.jerseyNumber)")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                            .layoutPriority(1)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .layoutPriority(1)

            // Right-side badges
            HStack(spacing: 6) {
                // Goals / Assists / Saves
                if player.totalGoals > 0 {
                    statBadge(icon: "⚽", value: player.totalGoals, color: .green)
                }
                if player.totalAssists > 0 {
                    statBadge(icon: "🅰️", value: player.totalAssists, color: .blue)
                }
                if player.totalSaves > 0 {
                    statBadge(icon: "🧤", value: player.totalSaves, color: .indigo)
                }

                // Forms indicator
                formsIndicator

                // Gender pill — only when co-ed
                if season.isCoed {
                    Text(player.gender)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(player.genderColor)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(player.genderColor.opacity(0.12))
                        .clipShape(Capsule())
                }
            }
        }
    }

    private var borderColor: Color {
        season.isCoed ? player.genderColor : season.primaryColor
    }

    @ViewBuilder
    private var formsIndicator: some View {
        let p = formProgress
        if p.total > 0 {
            let allSigned = p.signed == p.total
            let noneSigned = p.signed == 0
            HStack(spacing: 2) {
                Image(systemName: allSigned ? "checkmark.seal.fill" : (noneSigned ? "seal" : "seal.fill"))
                    .font(.system(size: 12))
                    .foregroundStyle(allSigned ? .green : (noneSigned ? .secondary : .orange))
                Text("\(p.signed)/\(p.total)")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.secondary)
            }
        }
    }

    private func medalEmoji(_ rank: Int) -> String {
        switch rank {
        case 1: return "🥇"
        case 2: return "🥈"
        case 3: return "🥉"
        default: return ""
        }
    }

    private func statBadge(icon: String, value: Int, color: Color) -> some View {
        HStack(spacing: 2) {
            Text(icon).font(.system(size: 11))
            Text("\(value)").font(.caption.weight(.bold)).foregroundStyle(color)
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 3)
        .background(color.opacity(0.1))
        .clipShape(Capsule())
    }
}
