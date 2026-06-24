import SwiftUI

struct HomeView: View {
    let season: Season
    @Binding var selectedTab: Int

    private var activePlayers: [Player] {
        (season.players ?? []).filter { !$0.isArchived }
    }

    /// Top 3 goal scorers (stat > 0, ties share rank).
    private var goalLeaders: [(player: Player, rank: Int)] {
        rankLeaders { $0.totalGoals }
    }

    /// Top 3 goalies by total saves.
    private var goalieLeaders: [(player: Player, rank: Int)] {
        rankLeaders { $0.totalSaves }
    }

    private func rankLeaders(by stat: (Player) -> Int) -> [(player: Player, rank: Int)] {
        let sorted = activePlayers
            .filter { stat($0) > 0 }
            .sorted { stat($0) > stat($1) }
        var result: [(Player, Int)] = []
        var lastStat = -1
        var lastRank = 0
        for (idx, player) in sorted.enumerated() {
            let rank = stat(player) == lastStat ? lastRank : idx + 1
            if rank > 3 { break }
            result.append((player, rank))
            lastStat = stat(player)
            lastRank = rank
        }
        return result
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    // ── Logo + team name ─────────────────────────────
                    VStack(spacing: 12) {
                        Button { selectedTab = 4 } label: { logoView }
                            .buttonStyle(.plain)

                        Text(season.teamName.isEmpty ? "Your Team" : season.teamName)
                            .font(.largeTitle.bold())
                            .foregroundStyle(.primary)
                    }
                    .padding(.top, 16)

                    // ── Record card ──────────────────────────────────
                    recordCard

                    // ── Goals For / Goals Against ────────────────────
                    goalsCard

                    // ── Stat leaders ─────────────────────────────────
                    leaderSection(
                        title: "Top Goal Scorers",
                        icon: "soccerball",
                        leaders: goalLeaders,
                        statValue: { $0.totalGoals },
                        statLabel: "goals"
                    )

                    leaderSection(
                        title: "Top Goalies",
                        icon: "hand.raised.fill",
                        leaders: goalieLeaders,
                        statValue: { $0.totalSaves },
                        statLabel: "saves"
                    )

                    Spacer(minLength: 24)
                }
                .padding(.horizontal, 20)
            }
            .navigationTitle("Home")
            .navigationBarTitleDisplayMode(.inline)
            .background(Color(.systemGroupedBackground))
        }
    }

    // MARK: - Logo (user-uploaded crest, with generic fallback)

    @ViewBuilder
    private var logoView: some View {
        let shape = RoundedRectangle(cornerRadius: 16)
        if let data = season.logoData, let uiImage = UIImage(data: data) {
            Image(uiImage: uiImage)
                .resizable()
                .scaledToFit()
                .frame(width: 220, height: 240)
                .background(season.secondaryColor.opacity(0.08))
                .clipShape(shape)
                .overlay(shape.strokeBorder(season.primaryColor, lineWidth: 4))
                .shadow(color: .black.opacity(0.15), radius: 6, y: 3)
        } else {
            shape
                .fill(season.secondaryColor.opacity(0.15))
                .frame(width: 220, height: 240)
                .overlay {
                    Image(systemName: "soccerball")
                        .font(.system(size: 100))
                        .foregroundStyle(season.secondaryColor)
                }
                .overlay(shape.strokeBorder(season.primaryColor, lineWidth: 4))
                .shadow(color: .black.opacity(0.1), radius: 6, y: 3)
        }
    }

    // MARK: - Record card

    private var recordCard: some View {
        HStack(spacing: 0) {
            recordStat(label: "WINS",   value: season.wins,   color: season.primaryColor)
            Divider().frame(height: 50)
            recordStat(label: "LOSSES", value: season.losses, color: .red)
            Divider().frame(height: 50)
            recordStat(label: "DRAWS",  value: season.draws,  color: .secondary)
        }
        .padding(.vertical, 16)
        .frame(maxWidth: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color(.systemBackground))
                .shadow(color: .black.opacity(0.06), radius: 4, y: 2)
        )
    }

    private func recordStat(label: String, value: Int, color: Color) -> some View {
        VStack(spacing: 4) {
            Text("\(value)")
                .font(.system(size: 34, weight: .bold, design: .rounded))
                .foregroundStyle(color)
            Text(label)
                .font(.caption2.weight(.semibold))
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: - Goals For / Goals Against

    private var goalsCard: some View {
        VStack(spacing: 8) {
            HStack(spacing: 0) {
                goalsStat(label: "GOALS FOR",     value: season.goalsFor,     color: .green)
                Divider().frame(height: 50)
                goalsStat(label: "GOALS AGAINST", value: season.goalsAgainst, color: .red)
            }

            // Differential
            let diff = season.goalDifferential
            HStack(spacing: 4) {
                Image(systemName: diff > 0 ? "arrow.up.right.circle.fill" :
                                  diff < 0 ? "arrow.down.right.circle.fill" :
                                             "equal.circle.fill")
                    .foregroundStyle(diff > 0 ? .green : diff < 0 ? .red : .secondary)
                Text(diff == 0 ? "Even" : (diff > 0 ? "+\(diff)" : "\(diff)"))
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(diff > 0 ? .green : diff < 0 ? .red : .secondary)
            }
        }
        .padding(.vertical, 14)
        .frame(maxWidth: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color(.systemBackground))
                .shadow(color: .black.opacity(0.06), radius: 4, y: 2)
        )
    }

    private func goalsStat(label: String, value: Int, color: Color) -> some View {
        VStack(spacing: 4) {
            Text("\(value)")
                .font(.system(size: 30, weight: .bold, design: .rounded))
                .foregroundStyle(color)
            Text(label)
                .font(.caption2.weight(.semibold))
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: - Leader list

    @ViewBuilder
    private func leaderSection(
        title: String,
        icon: String,
        leaders: [(player: Player, rank: Int)],
        statValue: @escaping (Player) -> Int,
        statLabel: String
    ) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Image(systemName: icon)
                    .foregroundStyle(season.primaryColor)
                Text(title)
                    .font(.headline)
            }
            .padding(.horizontal, 4)

            VStack(spacing: 0) {
                if leaders.isEmpty {
                    HStack {
                        Image(systemName: "chart.bar")
                            .foregroundStyle(.secondary)
                        Text("No \(statLabel) yet")
                            .foregroundStyle(.secondary)
                            .font(.subheadline)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 20)
                } else {
                    ForEach(Array(leaders.enumerated()), id: \.element.player.id) { idx, entry in
                        leaderRow(
                            player: entry.player,
                            rank: entry.rank,
                            value: statValue(entry.player)
                        )
                        if idx < leaders.count - 1 {
                            Divider().padding(.leading, 56)
                        }
                    }
                }
            }
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color(.systemBackground))
                    .shadow(color: .black.opacity(0.05), radius: 3, y: 1)
            )
        }
    }

    private func leaderRow(player: Player, rank: Int, value: Int) -> some View {
        HStack(spacing: 12) {
            Text(medalEmoji(rank))
                .font(.system(size: 26))
                .frame(width: 36)

            PlayerPhotoView(player: player, size: 32)
                .overlay(Circle().strokeBorder(player.genderColor, lineWidth: 1.5))

            Text(player.name)
                .font(.body.weight(.medium))

            Spacer()

            Text("\(value)")
                .font(.title3.weight(.bold))
                .foregroundStyle(season.primaryColor)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
    }

    private func medalEmoji(_ rank: Int) -> String {
        switch rank {
        case 1: return "🥇"
        case 2: return "🥈"
        case 3: return "🥉"
        default: return ""
        }
    }
}
