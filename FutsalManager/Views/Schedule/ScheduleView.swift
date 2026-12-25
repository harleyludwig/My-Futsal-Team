import SwiftUI
import SwiftData

struct ScheduleView: View {
    let season: Season
    @Environment(\.modelContext) private var context
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.isHalfOpen) private var isHalfOpen

    @State private var showAddGame = false
    @State private var entryGame: Game?
    @State private var editingGame: Game?
    @State private var selectedGameID: UUID?

    private var viewModel: ScheduleViewModel { ScheduleViewModel(context: context) }
    private var primary: Color { season.primaryColorAdjusted(for: colorScheme) }

    private var upcoming: [Game] {
        (season.games ?? [])
            .filter { $0.status == "scheduled" }
            .sorted { $0.date < $1.date }
    }

    private var completed: [Game] {
        (season.games ?? [])
            .filter { $0.status == "completed" }
            .sorted { $0.date > $1.date }
    }

    private var teamName: String {
        season.teamName.isEmpty ? "Us" : season.teamName
    }

    private var selectedGame: Game? {
        guard let id = selectedGameID else { return nil }
        return (season.games ?? []).first { $0.id == id }
    }

    private static let dateFmt: DateFormatter = {
        let f = DateFormatter()
        f.dateStyle = .medium
        f.timeStyle = .short
        return f
    }()

    var body: some View {
        HalfOpenSplit(
            swapInPortrait: true,
            alwaysSplitInLandscape: true,
            alwaysSplitInPortrait: true,
            leadingFraction: 0.4
        ) {
            NavigationStack { listContent(selectRowInsteadOfOpen: false) }
        } leading: {
            // Half-open master pane: list, tap to select
            NavigationStack { listContent(selectRowInsteadOfOpen: true) }
        } trailing: {
            // Half-open detail pane: lineup planner for upcoming, recap for completed.
            Group {
                if let game = selectedGame {
                    if game.status == "completed" {
                        NavigationStack {
                            GameDetailView(game: game, season: season)
                                .toolbar {
                                    ToolbarItem(placement: .topBarTrailing) {
                                        Button {
                                            entryGame = game
                                        } label: {
                                            Label("Edit Stats", systemImage: "square.and.pencil")
                                        }
                                    }
                                }
                        }
                    } else {
                        GameLineupPanel(
                            game: game,
                            season: season,
                            onEditGame: { editingGame = game },
                            onCompleteGame: { entryGame = game }
                        )
                    }
                } else {
                    emptyDetail
                }
            }
            .background(Color(.secondarySystemBackground))
        }
        .sheet(isPresented: $showAddGame) {
            AddGameView(season: season, viewModel: viewModel)
        }
        .sheet(item: $editingGame) { game in
            AddGameView(season: season, viewModel: viewModel, editingGame: game)
        }
        .sheet(item: $entryGame) { game in
            GameEntryView(game: game, season: season, viewModel: viewModel)
        }
    }

    // MARK: - List

    @ViewBuilder
    private func listContent(selectRowInsteadOfOpen: Bool) -> some View {
        Group {
            if upcoming.isEmpty && completed.isEmpty {
                EmptyStateView(
                    icon: "calendar",
                    title: "No Games Yet",
                    subtitle: "Tap + to schedule your first game."
                )
            } else {
                List {
                    if !upcoming.isEmpty {
                        Section("Upcoming (\(upcoming.count))") {
                            ForEach(upcoming) { game in
                                Button {
                                    if selectRowInsteadOfOpen {
                                        selectedGameID = game.id
                                    } else {
                                        entryGame = game
                                    }
                                } label: {
                                    upcomingRow(game)
                                        .background(
                                            (selectRowInsteadOfOpen && selectedGameID == game.id)
                                                ? Color.accentColor.opacity(0.12)
                                                : Color.clear
                                        )
                                }
                                .tint(.primary)
                                .swipeActions {
                                    Button(role: .destructive) {
                                        viewModel.deleteGame(game, in: season)
                                        if selectedGameID == game.id { selectedGameID = nil }
                                    } label: {
                                        Label("Delete", systemImage: "trash")
                                    }
                                }
                            }
                        }
                    }

                    if !completed.isEmpty {
                        Section("Completed (\(completed.count))") {
                            ForEach(completed) { game in
                                if selectRowInsteadOfOpen {
                                    Button {
                                        selectedGameID = game.id
                                    } label: {
                                        completedRow(game)
                                            .background(
                                                selectedGameID == game.id
                                                    ? Color.accentColor.opacity(0.12)
                                                    : Color.clear
                                            )
                                    }
                                    .tint(.primary)
                                    .swipeActions {
                                        Button(role: .destructive) {
                                            viewModel.deleteGame(game, in: season)
                                            if selectedGameID == game.id { selectedGameID = nil }
                                        } label: {
                                            Label("Delete", systemImage: "trash")
                                        }
                                    }
                                } else {
                                    NavigationLink {
                                        GameDetailView(game: game, season: season)
                                    } label: {
                                        completedRow(game)
                                    }
                                    .swipeActions {
                                        Button(role: .destructive) {
                                            viewModel.deleteGame(game, in: season)
                                        } label: {
                                            Label("Delete", systemImage: "trash")
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
        .navigationTitle("Schedule")
        .toolbar {
            if #available(iOS 27.0, *) {
                ToolbarItem(placement: .topBarPinnedTrailing) {
                    Button { showAddGame = true } label: {
                        Image(systemName: "plus")
                    }
                }
            } else {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showAddGame = true } label: {
                        Image(systemName: "plus")
                    }
                }
            }
        }
        .overlay(alignment: .bottomTrailing) {
            Button {
                showAddGame = true
            } label: {
                Image(systemName: "plus")
                    .font(.title2.weight(.semibold))
                    .foregroundStyle(.white)
                    .frame(width: 56, height: 56)
                    .background(Circle().fill(Color.accentColor))
                    .shadow(color: .black.opacity(0.25), radius: 6, y: 3)
            }
            .buttonStyle(.plain)
            .padding(.trailing, 20)
            .padding(.bottom, 24)
            .accessibilityLabel("Add Game")
        }
    }

    // MARK: - Empty detail

    private var emptyDetail: some View {
        VStack(spacing: 12) {
            Image(systemName: "sportscourt")
                .font(.system(size: 60))
                .foregroundStyle(.tertiary)
            Text("Select a game")
                .font(.title3.weight(.semibold))
                .foregroundStyle(.secondary)
            Text("Tap a game on the other side to plan the positions you'll start.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - Rows

    private func upcomingRow(_ game: Game) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Image(systemName: "calendar")
                    .foregroundStyle(primary)
                Text(Self.dateFmt.string(from: game.date))
                    .font(.subheadline.weight(.medium))
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
            }
            HStack(spacing: 4) {
                Text("vs \(game.opponentName.isEmpty ? "Opponent" : game.opponentName)")
                    .font(.body.weight(.semibold))
                if !game.location.isEmpty {
                    Text("@ \(game.location)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(.vertical, 2)
    }

    private func completedRow(_ game: Game) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(Self.dateFmt.string(from: game.date))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
            }

            HStack(spacing: 4) {
                Text(teamName).font(.subheadline).foregroundStyle(.secondary)
                Text("\(game.ourScore)")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(game.ourScore > game.opponentScore ? .green : .primary)
                Text("–").font(.subheadline).foregroundStyle(.secondary)
                Text("\(game.opponentScore)")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(game.opponentScore > game.ourScore ? .red : .primary)
                Text(game.opponentName.isEmpty ? "Opponent" : game.opponentName)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            let (label, color): (String, Color) =
                game.ourScore > game.opponentScore ? ("WIN", .green) :
                game.ourScore < game.opponentScore ? ("LOSS", .red) :
                                                     ("DRAW", .orange)
            Text(label)
                .font(.caption.weight(.bold))
                .foregroundStyle(.white)
                .padding(.horizontal, 8)
                .padding(.vertical, 2)
                .background(Capsule().fill(color))
        }
        .padding(.vertical, 2)
    }
}
