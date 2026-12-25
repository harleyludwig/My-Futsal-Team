import SwiftUI
import SwiftData

struct RosterView: View {
    let season: Season
    @Environment(\.modelContext) private var context
    @Environment(\.isHalfOpen) private var isHalfOpen

    @State private var showAddPlayer = false
    @State private var editingPlayer: Player?
    @State private var showArchived = false
    @State private var selectedPlayerID: UUID?

    private var activePlayers: [Player] {
        (season.players ?? [])
            .filter { !$0.isArchived }
            .sorted {
                if $0.sortOrder != $1.sortOrder { return $0.sortOrder < $1.sortOrder }
                return $0.name < $1.name
            }
    }

    private var selectedPlayer: Player? {
        guard let id = selectedPlayerID else { return nil }
        return activePlayers.first { $0.id == id }
    }

    private func applyReorder(movingIDs: [UUID], before targetID: UUID?) {
        var ordered = activePlayers
        let moving = Set(movingIDs)
        var moved: [Player] = []
        moved.reserveCapacity(moving.count)
        ordered.removeAll { player in
            guard moving.contains(player.id) else { return false }
            moved.append(player)
            return true
        }
        if let targetID, let idx = ordered.firstIndex(where: { $0.id == targetID }) {
            ordered.insert(contentsOf: moved, at: idx)
        } else {
            ordered.append(contentsOf: moved)
        }
        for (index, player) in ordered.enumerated() {
            player.sortOrder = index
        }
        try? context.save()
    }

    /// Maps player ID → medal rank (1, 2, 3) for top goal scorers.
    private var goalLeaderRanks: [UUID: Int] {
        let leaders = activePlayers
            .filter { $0.totalGoals > 0 }
            .sorted { $0.totalGoals > $1.totalGoals }
        var ranks: [UUID: Int] = [:]
        var lastGoals = -1
        var lastRank = 0
        for (idx, player) in leaders.enumerated() {
            let rank = player.totalGoals == lastGoals ? lastRank : idx + 1
            if rank <= 3 { ranks[player.id] = rank }
            lastGoals = player.totalGoals
            lastRank = rank
        }
        return ranks
    }

    var body: some View {
        HalfOpenSplit(
            swapInPortrait: true,
            alwaysSplitInLandscape: true,
            alwaysSplitInPortrait: true,
            leadingFraction: 0.4
        ) {
            // Full (open / portrait non-split): normal list experience
            NavigationStack { playerListContent(selectRowInsteadOfEdit: false) }
        } leading: {
            // Half-open master pane: the list, tap to select (not edit)
            NavigationStack { playerListContent(selectRowInsteadOfEdit: true) }
        } trailing: {
            // Half-open detail pane
            detailPane
                .background(Color(.secondarySystemBackground))
        }
        .sheet(isPresented: $showAddPlayer) {
            PlayerDetailView(season: season)
        }
        .sheet(item: $editingPlayer) { player in
            PlayerDetailView(season: season, editingPlayer: player)
        }
    }

    // MARK: - List (shared)

    @ViewBuilder
    private func playerListContent(selectRowInsteadOfEdit: Bool) -> some View {
        List {
            Section {
                if activePlayers.isEmpty {
                    EmptyStateView(
                        icon: "person.3",
                        title: "No Players Yet",
                        subtitle: "Tap + to add players to your roster."
                    )
                    .listRowBackground(Color.clear)
                } else {
                    playerRows(selectRowInsteadOfEdit: selectRowInsteadOfEdit)
                }
            } header: {
                HStack {
                    Text("Players (\(activePlayers.count))")
                    Spacer()
                    if season.isCoed {
                        let girls = activePlayers.filter { $0.gender == "Girl" }.count
                        let boys  = activePlayers.filter { $0.gender == "Boy" }.count
                        HStack(spacing: 8) {
                            Label("\(girls)F", systemImage: "person.fill").foregroundStyle(.pink)
                            Label("\(boys)M", systemImage: "person.fill").foregroundStyle(.blue)
                        }
                        .font(.caption)
                    }
                }
            }
        }
        .reorderPlayersIfAvailable { movingIDs, targetID in
            applyReorder(movingIDs: movingIDs, before: targetID)
        }
        .navigationTitle("Roster")
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button { showArchived = true } label: {
                    Label("Archived", systemImage: "archivebox")
                }
            }
            if #available(iOS 27.0, *) {
                ToolbarItem(placement: .topBarPinnedTrailing) {
                    Button { showAddPlayer = true } label: {
                        Image(systemName: "plus")
                    }
                }
            } else {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showAddPlayer = true } label: {
                        Image(systemName: "plus")
                    }
                }
            }
        }
        .navigationDestination(isPresented: $showArchived) {
            ArchivedPlayersView(season: season)
        }
        .overlay(alignment: .bottomTrailing) {
            Button {
                showAddPlayer = true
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
            .accessibilityLabel("Add Player")
        }
    }

    @ViewBuilder
    private func playerRows(selectRowInsteadOfEdit: Bool) -> some View {
        if #available(iOS 27.0, *) {
            ForEach(activePlayers) { player in
                playerRow(for: player, selectRowInsteadOfEdit: selectRowInsteadOfEdit)
            }
            .reorderable()
        } else {
            ForEach(activePlayers) { player in
                playerRow(for: player, selectRowInsteadOfEdit: selectRowInsteadOfEdit)
            }
        }
    }

    @ViewBuilder
    private func playerRow(for player: Player, selectRowInsteadOfEdit: Bool) -> some View {
        Button {
            if selectRowInsteadOfEdit {
                selectedPlayerID = player.id
            } else {
                editingPlayer = player
            }
        } label: {
            PlayerRowView(
                player: player,
                season: season,
                goalRank: goalLeaderRanks[player.id]
            )
            .background(
                (selectRowInsteadOfEdit && selectedPlayerID == player.id)
                    ? Color.accentColor.opacity(0.12)
                    : Color.clear
            )
        }
        .buttonStyle(.plain)
        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
            Button(role: .destructive) {
                RosterViewModel(context: context).removePlayer(player, from: season)
                if selectedPlayerID == player.id { selectedPlayerID = nil }
            } label: {
                Label("Remove", systemImage: "trash")
            }
        }
    }

    // MARK: - Detail pane (half-open only)

    @ViewBuilder
    private var detailPane: some View {
        if let player = selectedPlayer {
            PlayerDetailPanel(
                season: season,
                player: player,
                onEdit: { editingPlayer = player },
                onArchive: {
                    player.isArchived = true
                    try? context.save()
                    selectedPlayerID = nil
                }
            )
        } else {
            VStack(spacing: 12) {
                Image(systemName: "person.crop.circle")
                    .font(.system(size: 60))
                    .foregroundStyle(.tertiary)
                Text("Select a player")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(.secondary)
                Text("Tap a player on the other side to see their details, stats, and edit controls.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}

// MARK: - Player Detail Panel

private struct PlayerDetailPanel: View {
    let season: Season
    let player: Player
    let onEdit: () -> Void
    let onArchive: () -> Void

    @Environment(\.modelContext) private var modelContext

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                // Photo + name header
                VStack(spacing: 12) {
                    PlayerPhotoView(player: player, size: 120)
                        .overlay(Circle().strokeBorder(player.genderColor, lineWidth: 3))

                    Text(player.name)
                        .font(.title2.bold())

                    HStack(spacing: 12) {
                        if !player.jerseyNumber.isEmpty {
                            Text("#\(player.jerseyNumber)")
                                .font(.headline.weight(.semibold))
                                .foregroundStyle(.secondary)
                        }
                        Text(season.formatTrackingValue(player.trackingValue))
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(.top, 24)

                // Stats row
                HStack(spacing: 10) {
                    statTile(label: "Goals",   value: player.totalGoals,   color: .green)
                    statTile(label: "Assists", value: player.totalAssists, color: .blue)
                    statTile(label: "Saves",   value: player.totalSaves,   color: .indigo)
                }
                .padding(.horizontal, 16)

                // Parent contact
                if !player.parentPhone.isEmpty {
                    infoCard(icon: "phone.fill", label: "Parent Phone", value: player.parentPhone)
                        .padding(.horizontal, 16)
                }

                // Form tracking
                formsSection
                    .padding(.horizontal, 16)

                // Actions
                VStack(spacing: 10) {
                    Button(action: onEdit) {
                        Label("Edit Player", systemImage: "square.and.pencil")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)

                    Button(role: .destructive, action: onArchive) {
                        Label("Archive", systemImage: "archivebox")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.large)
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)

                Spacer(minLength: 24)
            }
        }
    }

    // MARK: Forms

    private var templates: [FormTemplate] {
        (season.formTemplates ?? []).sorted { $0.sortOrder < $1.sortOrder }
    }

    private func isSigned(_ template: FormTemplate) -> Bool {
        (player.formCompletions ?? [])
            .first(where: { $0.template?.id == template.id })?
            .isSigned ?? false
    }

    private func toggleCompletion(for template: FormTemplate) {
        let existing = (player.formCompletions ?? [])
            .first(where: { $0.template?.id == template.id })
        if let completion = existing {
            completion.isSigned.toggle()
            completion.signedAt = completion.isSigned ? Date() : nil
        } else {
            let completion = FormCompletion(isSigned: true)
            completion.template = template
            completion.player = player
            modelContext.insert(completion)
        }
        try? modelContext.save()
    }

    @ViewBuilder
    private var formsSection: some View {
        if templates.isEmpty {
            EmptyView()
        } else {
            let completedCount = templates.filter { isSigned($0) }.count
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Label("Forms", systemImage: "doc.text")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text("\(completedCount) / \(templates.count)")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(completedCount == templates.count ? .green : .secondary)
                }

                VStack(spacing: 0) {
                    ForEach(Array(templates.enumerated()), id: \.element.id) { idx, template in
                        let signed = isSigned(template)
                        Button {
                            toggleCompletion(for: template)
                        } label: {
                            HStack(spacing: 12) {
                                Image(systemName: signed ? "checkmark.circle.fill" : "circle")
                                    .font(.title3)
                                    .foregroundStyle(signed ? .green : .secondary)
                                Text(template.name)
                                    .font(.body)
                                    .foregroundStyle(signed ? .primary : .secondary)
                                Spacer()
                                Text(signed ? "Completed" : "Not completed")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(signed ? .green : .orange)
                            }
                            .contentShape(Rectangle())
                            .padding(.vertical, 10)
                            .padding(.horizontal, 14)
                        }
                        .buttonStyle(.plain)

                        if idx < templates.count - 1 {
                            Divider().padding(.leading, 48)
                        }
                    }
                }
                .background(
                    RoundedRectangle(cornerRadius: 14)
                        .fill(Color(.systemBackground))
                )
            }
        }
    }

    private func statTile(label: String, value: Int, color: Color) -> some View {
        VStack(spacing: 4) {
            Text("\(value)")
                .font(.system(size: 34, weight: .bold, design: .rounded))
                .foregroundStyle(color)
            Text(label.uppercased())
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
        .background(
            RoundedRectangle(cornerRadius: 14)
                .fill(Color(.systemBackground))
        )
    }

    private func infoCard(icon: String, label: String, value: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .foregroundStyle(.secondary)
                .frame(width: 24)
            VStack(alignment: .leading, spacing: 2) {
                Text(label)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(value)
                    .font(.body.weight(.medium))
            }
            Spacer()
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 14)
                .fill(Color(.systemBackground))
        )
    }
}

private extension View {
    /// Wires up `.reorderContainer(for: Player.self, itemID: \.id)` on iOS 27+.
    @ViewBuilder
    func reorderPlayersIfAvailable(onReorder: @escaping (_ movingIDs: [UUID], _ before: UUID?) -> Void) -> some View {
        if #available(iOS 27.0, *) {
            self.reorderContainer(for: Player.self, itemID: \.id) { difference in
                let targetID: UUID? = {
                    switch difference.destination.position {
                    case .before(let id): return id
                    case .end: return nil
                    }
                }()
                onReorder(difference.sources, targetID)
            }
        } else {
            self
        }
    }
}
