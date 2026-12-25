import SwiftUI
import StoreKit

private struct GoalRow: Identifiable {
    let id = UUID()
    var scorerID: UUID? = nil
    var assistID: UUID? = nil
}

private struct GoalieRow: Identifiable {
    let id = UUID()
    var playerID: UUID? = nil
    var saves: Int = 0
}

struct GameEntryView: View {
    let game: Game
    let season: Season
    let viewModel: ScheduleViewModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.requestReview) private var requestReview

    private var primary: Color { season.primaryColorAdjusted(for: colorScheme) }

    @State private var ourScore: Int = 0
    @State private var opponentScore: Int = 0
    @State private var goals: [GoalRow] = []
    @State private var goalies: [GoalieRow] = []
    @State private var showValidationAlert = false
    @State private var validationMessage = ""

    /// Active roster, sorted, ready for the pickers. We keep Players (not just
    /// names) so we can store stable UUIDs on the resulting GoalEvents /
    /// GoalieAppearances and survive future renames.
    private var rosterPlayers: [Player] {
        (season.players ?? [])
            .filter { !$0.isArchived }
            .sorted { $0.name < $1.name }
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
            .alert("Check your entries", isPresented: $showValidationAlert) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(validationMessage)
            }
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
                        Picker("Scorer", selection: $goal.scorerID) {
                            Text("No scorer").tag(UUID?.none)
                            ForEach(rosterPlayers) { p in
                                Text(p.name).tag(Optional(p.id))
                            }
                        }
                        Picker("Assist", selection: $goal.assistID) {
                            Text("No assist").tag(UUID?.none)
                            ForEach(rosterPlayers) { p in
                                Text(p.name).tag(Optional(p.id))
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
                Text("Tip: Log \(ourScore) goals to match the final score. Saving will auto-bump the score if you log more.")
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
                        Picker("Goalie", selection: $row.playerID) {
                            Text("Pick goalie").tag(UUID?.none)
                            ForEach(rosterPlayers) { p in
                                Text(p.name).tag(Optional(p.id))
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
        ourScore = game.ourScore
        opponentScore = game.opponentScore
    }

    private func save() {
        // #2 Guard: if the game record was deleted out from under us (e.g.
        // via swipe-delete on the schedule list while this sheet was open),
        // bail out rather than mutating a tombstoned model.
        guard !game.isDeleted else { dismiss(); return }

        // #7 Validate goalie rows — a row with saves > 0 but no name is
        // silent data loss. Surface it to the coach.
        let incompleteGoalies = goalies.filter { $0.playerID == nil && $0.saves > 0 }
        if !incompleteGoalies.isEmpty {
            validationMessage = "\(incompleteGoalies.count) goalie row(s) have saves logged but no goalie picked. Pick a goalie or delete the row."
            showValidationAlert = true
            return
        }

        // Resolve UUID selections to Player objects.
        let playerByID: [UUID: Player] = Dictionary(
            uniqueKeysWithValues: rosterPlayers.map { ($0.id, $0) }
        )

        let goalEntries: [(scorer: Player?, assist: Player?)] = goals.map { row in
            (row.scorerID.flatMap { playerByID[$0] },
             row.assistID.flatMap { playerByID[$0] })
        }
        let goalieEntries: [(player: Player, saves: Int)] = goalies.compactMap { row in
            guard let pid = row.playerID, let p = playerByID[pid] else { return nil }
            return (p, row.saves)
        }

        // #14 Reconcile score with logged goal count. If the coach logs more
        // goals than the score they entered, the goals are the source of truth.
        let resolvedScore = max(ourScore, goalEntries.count)

        viewModel.finalizeGame(
            game,
            ourScore: resolvedScore,
            opponentScore: opponentScore,
            goals: goalEntries,
            goalies: goalieEntries,
            in: season
        )

        // Review prompt: counted once per Save, gated to the 3rd completion
        // and once per app version. Lives here (not in the view model) so it
        // only fires on the coach-driven Save path, never from any programmatic
        // finalize that might happen later.
        AppMarketing.recordCompletedGameAndMaybeAskForReview(requestReview: requestReview)

        dismiss()
    }
}
