import SwiftUI

private struct GoalRow: Identifiable {
    let id = UUID()
    var scorerName: String? = nil
    var assistName: String? = nil
}

private struct GoalieRow: Identifiable {
    let id = UUID()
    var name: String = ""
    var saves: Int = 0
}

struct GameEntryView: View {
    let game: Game
    let season: Season
    let viewModel: ScheduleViewModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme

    private var primary: Color { season.primaryColorAdjusted(for: colorScheme) }

    @State private var ourScore: Int = 0
    @State private var opponentScore: Int = 0
    @State private var goals: [GoalRow] = []
    @State private var goalies: [GoalieRow] = []

    private var rosterNames: [String] {
        (season.players ?? [])
            .filter { !$0.isArchived }
            .map(\.name)
            .sorted()
    }

    var body: some View {
        NavigationStack {
            Form {
                gameInfoSection
                scoreSection
                goalsSection
                goaliesSection
            }
            .navigationTitle("Enter Results")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }
                }
            }
            .onAppear(perform: prefill)
        }
    }

    // MARK: - Sections

    private var gameInfoSection: some View {
        Section("Game") {
            LabeledContent("Opponent") {
                Text(game.opponentName.isEmpty ? "Opponent" : game.opponentName)
                    .foregroundStyle(.secondary)
            }
            LabeledContent("Date") {
                Text(game.date.formatted(date: .abbreviated, time: .shortened))
                    .foregroundStyle(.secondary)
            }
            if !game.location.isEmpty {
                LabeledContent("Location") {
                    Text(game.location).foregroundStyle(.secondary)
                }
            }
        }
    }

    private var scoreSection: some View {
        Section("Final Score") {
            Stepper(value: $ourScore, in: 0...30) {
                HStack {
                    Text("Our Score")
                    Spacer()
                    Text("\(ourScore)")
                        .font(.title3.weight(.bold))
                        .foregroundStyle(primary)
                }
            }
            Stepper(value: $opponentScore, in: 0...30) {
                HStack {
                    Text("Opponent Score")
                    Spacer()
                    Text("\(opponentScore)")
                        .font(.title3.weight(.bold))
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    @ViewBuilder
    private var goalsSection: some View {
        Section {
            if goals.isEmpty {
                Text("No goals added yet")
                    .foregroundStyle(.secondary)
                    .font(.subheadline)
            } else {
                ForEach($goals) { $goal in
                    VStack(spacing: 6) {
                        Picker("Scorer", selection: Binding(
                            get: { goal.scorerName ?? "" },
                            set: { goal.scorerName = $0.isEmpty ? nil : $0 }
                        )) {
                            Text("No scorer").tag("")
                            ForEach(rosterNames, id: \.self) { name in
                                Text(name).tag(name)
                            }
                        }
                        Picker("Assist", selection: Binding(
                            get: { goal.assistName ?? "" },
                            set: { goal.assistName = $0.isEmpty ? nil : $0 }
                        )) {
                            Text("No assist").tag("")
                            ForEach(rosterNames, id: \.self) { name in
                                Text(name).tag(name)
                            }
                        }
                    }
                }
                .onDelete { offsets in goals.remove(atOffsets: offsets) }
            }
            Button {
                goals.append(GoalRow())
            } label: {
                Label("Add Goal", systemImage: "plus.circle.fill")
                    .foregroundStyle(primary)
            }
        } header: {
            HStack {
                Text("Our Goals")
                Spacer()
                Text("\(goals.count) logged").font(.caption).foregroundStyle(.secondary)
            }
        } footer: {
            if goals.count != ourScore && ourScore > 0 {
                Text("Tip: Log \(ourScore) goals to match the final score and update player stats.")
                    .font(.caption)
            }
        }
    }

    @ViewBuilder
    private var goaliesSection: some View {
        Section {
            if goalies.isEmpty {
                Text("No goalies added yet")
                    .foregroundStyle(.secondary)
                    .font(.subheadline)
            } else {
                ForEach($goalies) { $row in
                    VStack(spacing: 6) {
                        Picker("Goalie", selection: $row.name) {
                            Text("Pick goalie").tag("")
                            ForEach(rosterNames, id: \.self) { name in
                                Text(name).tag(name)
                            }
                        }
                        Stepper(value: $row.saves, in: 0...50) {
                            HStack {
                                Text("Saves")
                                Spacer()
                                Text("\(row.saves)")
                                    .font(.body.weight(.bold))
                                    .foregroundStyle(.indigo)
                            }
                        }
                    }
                }
                .onDelete { offsets in goalies.remove(atOffsets: offsets) }
            }
            Button {
                goalies.append(GoalieRow())
            } label: {
                Label("Add Goalie", systemImage: "plus.circle.fill")
                    .foregroundStyle(primary)
            }
        } header: {
            HStack {
                Text("Goalies")
                Spacer()
                Text("\(goalies.count) logged").font(.caption).foregroundStyle(.secondary)
            }
        } footer: {
            Text("Add a row per keeper who played. Saves credit to that player's totals.")
                .font(.caption)
        }
    }

    // MARK: - Actions

    private func prefill() {
        // Pre-fill with whatever was on the game already (in case the user re-opens
        // an entry mid-flight). No-op for a fresh scheduled game.
        ourScore = game.ourScore
        opponentScore = game.opponentScore
    }

    private func save() {
        let goalEntries: [(scorer: String?, assist: String?)] = goals.map {
            ($0.scorerName, $0.assistName)
        }
        let goalieEntries = goalies.map { (name: $0.name, saves: $0.saves) }
        viewModel.finalizeGame(
            game,
            ourScore: ourScore,
            opponentScore: opponentScore,
            goals: goalEntries,
            goalies: goalieEntries,
            in: season
        )
        dismiss()
    }
}
