import SwiftUI

struct GameDetailView: View {
    let game: Game
    let season: Season

    private var goals: [GoalEvent] {
        (game.goals ?? []).sorted { $0.timestamp < $1.timestamp }
    }

    private var goalies: [GoalieAppearance] {
        (game.goalieAppearances ?? []).sorted { $0.saves > $1.saves }
    }

    private var teamName: String {
        season.teamName.isEmpty ? "Us" : season.teamName
    }

    private static let dateFmt: DateFormatter = {
        let f = DateFormatter()
        f.dateStyle = .medium
        f.timeStyle = .short
        return f
    }()

    var body: some View {
        List {
            // Final Score
            Section {
                HStack {
                    Spacer()
                    VStack(spacing: 4) {
                        Text("Final Score")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                        HStack(alignment: .firstTextBaseline, spacing: 12) {
                            VStack {
                                Text("\(game.ourScore)")
                                    .font(.system(size: 48, weight: .bold, design: .rounded))
                                    .foregroundStyle(.green)
                                Text(teamName)
                                    .font(.caption.weight(.semibold))
                            }
                            Text("–")
                                .font(.title.weight(.light))
                                .foregroundStyle(.secondary)
                            VStack {
                                Text("\(game.opponentScore)")
                                    .font(.system(size: 48, weight: .bold, design: .rounded))
                                    .foregroundStyle(.red)
                                Text(game.opponentName.isEmpty ? "Opponent" : game.opponentName)
                                    .font(.caption.weight(.semibold))
                            }
                        }
                    }
                    Spacer()
                }
                .listRowBackground(Color.clear)
            }

            // Game Info
            Section("Game Info") {
                LabeledContent("Date", value: Self.dateFmt.string(from: game.date))
                if !game.location.isEmpty {
                    LabeledContent("Location", value: game.location)
                }
            }

            // Goals
            if !goals.isEmpty {
                Section("Goals") {
                    ForEach(goals) { goal in
                        HStack(spacing: 10) {
                            Image(systemName: "soccerball")
                                .foregroundStyle(goal.isOurGoal ? .green : .red)
                                .frame(width: 20)

                            VStack(alignment: .leading, spacing: 2) {
                                Text(goal.isOurGoal ? teamName : (game.opponentName.isEmpty ? "Opponent" : game.opponentName))
                                    .font(.subheadline.weight(.medium))
                                if let scorer = goal.scorerName, !scorer.isEmpty {
                                    HStack(spacing: 8) {
                                        Text("⚽ \(scorer)")
                                        if let assist = goal.assistName, !assist.isEmpty {
                                            Text("🅰️ \(assist)")
                                        }
                                    }
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                }
                            }

                            Spacer()
                        }
                    }
                }
            }

            // Goalies
            if !goalies.isEmpty {
                Section("Goalies") {
                    ForEach(goalies) { app in
                        HStack(spacing: 10) {
                            Text("🧤")
                            Text(app.goalieName)
                                .font(.subheadline.weight(.medium))
                            Spacer()
                            Text("\(app.saves) saves")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.indigo)
                        }
                    }
                }
            }

            if goals.isEmpty && goalies.isEmpty {
                Section {
                    Text("No events recorded.")
                        .foregroundStyle(.secondary)
                        .font(.subheadline)
                }
            }
        }
        .navigationTitle(gameTitle)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                ShareLink(
                    item: AppMarketing.appStoreURL,
                    message: Text(AppMarketing.shareMessage)
                ) {
                    Image(systemName: "square.and.arrow.up")
                }
            }
        }
    }

    private var gameTitle: String {
        if !game.name.isEmpty { return game.name }
        let opp = game.opponentName.isEmpty ? "Opponent" : game.opponentName
        return "vs \(opp)"
    }
}
