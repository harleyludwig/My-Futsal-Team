import SwiftUI

struct PlayerRowView: View {
    let player: Player
    var goalRank: Int? = nil   // 1, 2, or 3 for medal display

    var body: some View {
        HStack(spacing: 12) {
            // Photo
            PlayerPhotoView(player: player, size: 44)
                .overlay(Circle().strokeBorder(player.genderColor, lineWidth: 2))

            // Name / Grade
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 4) {
                    if let rank = goalRank {
                        Text(medalEmoji(rank))
                            .font(.system(size: 14))
                    }
                    Text(player.name)
                        .font(.body.weight(.medium))
                }
                HStack(spacing: 6) {
                    Text(player.grade.isEmpty ? "No grade" : player.grade)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    if !player.jerseyNumber.isEmpty {
                        Text("#\(player.jerseyNumber)")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                    }
                }
            }

            Spacer()

            // Right-side badges
            HStack(spacing: 6) {
                // Goals / Saves
                if player.totalGoals > 0 {
                    statBadge(icon: "⚽", value: player.totalGoals, color: .green)
                }
                if player.totalSaves > 0 {
                    statBadge(icon: "🧤", value: player.totalSaves, color: .indigo)
                }

                // Form status indicators
                formBadge(
                    systemImage: player.waiverSigned ? "checkmark.seal.fill" : "checkmark.seal",
                    color: player.waiverSigned ? .green : .orange,
                    tooltip: "Waiver"
                )
                gradeCheckBadge(status: player.gradeCheckStatus)

                // Gender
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

    private func formBadge(systemImage: String, color: Color, tooltip: String) -> some View {
        Image(systemName: systemImage)
            .font(.system(size: 13))
            .foregroundStyle(color)
    }

    @ViewBuilder
    private func gradeCheckBadge(status: String) -> some View {
        switch status {
        case "Eligible":
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 13))
                .foregroundStyle(.green)
        case "Ineligible":
            Image(systemName: "xmark.circle.fill")
                .font(.system(size: 13))
                .foregroundStyle(.red)
        default:
            Image(systemName: "clock")
                .font(.system(size: 13))
                .foregroundStyle(.orange)
        }
    }
}
