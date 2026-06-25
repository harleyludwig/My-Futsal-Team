import SwiftUI

struct HomeView: View {
    let season: Season
    @Binding var selectedTab: Int

    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.modelContext) private var context
    @AppStorage(AppSettingKeys.showTopScorers) private var showTopScorers = true
    @AppStorage(AppSettingKeys.showTopAssists) private var showTopAssists = true
    @AppStorage(AppSettingKeys.showTopGoalies) private var showTopGoalies = true

    /// Hidden developer affordance: long-press the team logo for 1.5s to
    /// surface a dialog that seeds sample data (roster + forms + games).
    /// Used for demos / screenshots / testing.
    @State private var showSampleDataConfirm = false

    private var primary: Color { season.primaryColorAdjusted(for: colorScheme) }
    private var secondary: Color { season.secondaryColorAdjusted(for: colorScheme) }

    private var activePlayers: [Player] {
        (season.players ?? []).filter { !$0.isArchived }
    }

    private var goalLeaders: [(player: Player, rank: Int)] {
        rankLeaders { $0.totalGoals }
    }

    private var assistLeaders: [(player: Player, rank: Int)] {
        rankLeaders { $0.totalAssists }
    }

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
                            // Hidden long-press → sample data loader (dev only).
                            .simultaneousGesture(
                                LongPressGesture(minimumDuration: 1.5).onEnded { _ in
                                    showSampleDataConfirm = true
                                }
                            )

                        Text(season.teamName.isEmpty ? "Your Team" : season.teamName)
                            .font(.largeTitle.bold())
                            .foregroundStyle(.primary)
                    }
                    .padding(.top, 16)

                    // ── Record card ──────────────────────────────────
                    recordCard

                    // ── Next Game card ───────────────────────────────
                    nextGameCard

                    // ── Stat leaders (each optional via Settings) ────
                    if showTopScorers {
                        leaderSection(
                            title: "Top Goal Scorers",
                            icon: "soccerball",
                            leaders: goalLeaders,
                            statValue: { $0.totalGoals },
                            statLabel: "goals"
                        )
                    }

                    if showTopAssists {
                        leaderSection(
                            title: "Top Assist Leaders",
                            icon: "hand.thumbsup.fill",
                            leaders: assistLeaders,
                            statValue: { $0.totalAssists },
                            statLabel: "assists"
                        )
                    }

                    if showTopGoalies {
                        leaderSection(
                            title: "Top Goalies",
                            icon: "hand.raised.fill",
                            leaders: goalieLeaders,
                            statValue: { $0.totalSaves },
                            statLabel: "saves"
                        )
                    }

                    Spacer(minLength: 24)
                }
                .padding(.horizontal, 20)
            }
            .navigationTitle("Home")
            .navigationBarTitleDisplayMode(.inline)
            .background(Color(.systemGroupedBackground))
            .confirmationDialog("Developer: Sample Data",
                                isPresented: $showSampleDataConfirm,
                                titleVisibility: .visible) {
                Button("Load Sample Data") {
                    SampleData.populate(into: season, context: context)
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("Adds 12 players, 3 form templates, 3 completed games, and 5 upcoming games to this season. Existing data is preserved (so running twice will append).")
            }
        }
    }

    // MARK: - Logo — photo or emoji

    @ViewBuilder
    private var logoView: some View {
        let shape = RoundedRectangle(cornerRadius: 16)
        if season.imageMode == "emoji" && !season.emojiSymbol.isEmpty {
            shape
                .fill(secondary.opacity(0.15))
                .frame(width: 220, height: 240)
                .overlay {
                    Text(season.emojiSymbol)
                        .font(.system(size: 140))
                }
                .overlay(shape.strokeBorder(primary, lineWidth: 4))
                .shadow(color: .black.opacity(0.15), radius: 6, y: 3)
        } else if let data = season.logoData, let uiImage = UIImage(data: data) {
            Image(uiImage: uiImage)
                .resizable()
                .scaledToFit()
                .frame(width: 220, height: 240)
                .background(secondary.opacity(0.08))
                .clipShape(shape)
                .overlay(shape.strokeBorder(primary, lineWidth: 4))
                .shadow(color: .black.opacity(0.15), radius: 6, y: 3)
        } else {
            shape
                .fill(secondary.opacity(0.15))
                .frame(width: 220, height: 240)
                .overlay {
                    Image(systemName: "soccerball")
                        .font(.system(size: 100))
                        .foregroundStyle(secondary)
                }
                .overlay(shape.strokeBorder(primary, lineWidth: 4))
                .shadow(color: .black.opacity(0.1), radius: 6, y: 3)
        }
    }

    // MARK: - Record card

    private var recordCard: some View {
        HStack(spacing: 0) {
            recordStat(label: "WINS",   value: season.wins,   color: primary)
            Divider().frame(height: 50)
            recordStat(label: "LOSSES", value: season.losses, color: .red)
            Divider().frame(height: 50)
            recordStat(label: "DRAWS",  value: season.draws,  color: secondary)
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

    // MARK: - Next Game card

    private var nextGameCard: some View {
        Button {
            selectedTab = 3  // Schedule tab
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "calendar")
                    .font(.title2)
                    .foregroundStyle(primary)
                    .frame(width: 36)

                if let next = season.nextGame {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("NEXT GAME")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(.secondary)
                        Text(Self.nextGameDateFmt.string(from: next.date))
                            .font(.subheadline.weight(.medium))
                        HStack(spacing: 4) {
                            Text("vs \(next.opponentName.isEmpty ? "Opponent" : next.opponentName)")
                                .font(.body.weight(.semibold))
                            if !next.location.isEmpty {
                                Text("@ \(next.location)")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                } else {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("NEXT GAME")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(.secondary)
                        Text("No games scheduled")
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(.secondary)
                        Text("Tap to schedule one →")
                            .font(.caption)
                            .foregroundStyle(primary)
                    }
                }

                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
            .padding(16)
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(Color(.systemBackground))
                    .shadow(color: .black.opacity(0.06), radius: 4, y: 2)
            )
        }
        .buttonStyle(.plain)
    }

    private static let nextGameDateFmt: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "EEE, MMM d 'at' h:mm a"
        return f
    }()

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
                    .foregroundStyle(primary)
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
                .overlay(Circle().strokeBorder(
                    season.isCoed ? player.genderColor : primary,
                    lineWidth: 1.5
                ))

            Text(player.name)
                .font(.body.weight(.medium))

            Spacer()

            Text("\(value)")
                .font(.title3.weight(.bold))
                .foregroundStyle(primary)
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
