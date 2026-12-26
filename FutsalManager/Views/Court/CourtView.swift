import SwiftUI
import SwiftData

struct CourtView: View {
    let season: Season
    @Environment(\.modelContext) private var context
    @State private var showFormationPicker = false
    @State private var showClearConfirm = false
    @State private var showTutorial = false

    @AppStorage(AppSettingKeys.courtTutorialDone) private var tutorialDone = false
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.horizontalSizeClass) private var hSizeClass
    @State private var isHalfOpen = false
    @State private var selectedBenchPlayerID: UUID?

    /// The game whose lineup the court is bound to. Defaults to the season's next game.
    /// When nil, the court behaves like a free-form season lineup (no sync-back).
    @State private var activeGameID: UUID?
    /// Guards the two-way sync loop: true while we're applying a game's lineup to the slots,
    /// so the slot-change observer doesn't write it straight back.
    @State private var isApplyingGameLineup = false

    private var viewModel: CourtViewModel { CourtViewModel(context: context) }
    private var formation: Formation { Formation.named(season.selectedFormation) }
    // Regular width covers iPad, iPad in a wide Split View slot, and the
    // iPhone Duo's inner (unfolded) display — anywhere the court has room
    // for the roomier layout. Narrow Split View slots fall back to compact.
    private var isRegularWidth: Bool { hSizeClass == .regular }

    private var hasAnyPlayer: Bool {
        !((season.players ?? []).filter { !$0.isArchived }.isEmpty)
    }

    // MARK: - Active game binding

    /// Games eligible to drive the court: upcoming first (earliest → latest), then completed (most recent first).
    private var selectableGames: [Game] {
        let games = season.games ?? []
        let upcoming = games.filter { $0.status == "scheduled" }.sorted { $0.date < $1.date }
        let completed = games.filter { $0.status == "completed" }.sorted { $0.date > $1.date }
        return upcoming + completed
    }

    private var activeGame: Game? {
        guard let id = activeGameID else { return nil }
        return (season.games ?? []).first { $0.id == id }
    }

    /// Order-independent fingerprint of the first player in each slot queue,
    /// so we can observe "the starting lineup has changed" and write it back to the active game.
    private var startingLineupFingerprint: String {
        let pairs = (season.lineupSlots ?? [])
            .map { slot -> String in
                let firstID = slot.playerQueue.split(separator: ",").first.map(String.init) ?? ""
                return "\(slot.positionKey)=\(firstID)"
            }
            .sorted()
        return pairs.joined(separator: "|")
    }

    /// Writes each slot's first queued player into `game.plannedLineup`.
    private func syncSlotsToGame(_ game: Game) {
        guard !isApplyingGameLineup else { return }
        var map: [String: UUID] = [:]
        for slot in (season.lineupSlots ?? []) {
            let firstID = slot.playerQueue.split(separator: ",").first.flatMap { UUID(uuidString: String($0)) }
            if let id = firstID { map[slot.positionKey] = id }
        }
        game.plannedLineup = map
        try? context.save()
    }

    /// Replaces each slot's queue with the single player stored in `game.plannedLineup` for that position.
    private func applyGameLineupToSlots(_ game: Game) {
        isApplyingGameLineup = true
        defer { isApplyingGameLineup = false }

        // Pick the game's own formation if set, else leave the season formation.
        let name = game.effectiveFormationName(seasonDefault: season.selectedFormation)
        if name != season.selectedFormation {
            viewModel.changeFormation(to: Formation.named(name), in: season)
        }

        let planned = game.plannedLineup
        for slot in (season.lineupSlots ?? []) {
            if let id = planned[slot.positionKey] {
                slot.playerQueue = id.uuidString
            } else {
                slot.playerQueue = ""
            }
        }
        try? context.save()
    }

    var body: some View {
        NavigationStack {
            GeometryReader { geo in
                let landscape = geo.size.width > geo.size.height
                if isRegularWidth && landscape {
                    if isHalfOpen {
                        duoHalfOpenLandscape(geo: geo)
                    } else {
                        iPadLandscape(geo: geo)
                    }
                } else if isRegularWidth && isHalfOpen {
                    duoHalfOpenPortrait(geo: geo)
                } else if isRegularWidth {
                    iPadPortrait(geo: geo)
                } else {
                    portraitLayout(geo: geo)
                }
            }
            .background(Color(.systemGroupedBackground))
            .onHalfOpenChange { halfOpen in
                isHalfOpen = halfOpen
                if !halfOpen { selectedBenchPlayerID = nil }
            }
            .navigationTitle(season.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { toolbarItems }
            .confirmationDialog("Clear the court?", isPresented: $showClearConfirm) {
                Button("Clear Court", role: .destructive) { viewModel.clearCourt(in: season) }
                Button("Cancel", role: .cancel) {}
            } message: { Text("All players will return to the bench.") }
            .sheet(isPresented: $showFormationPicker) {
                FormationPickerView(season: season, viewModel: viewModel, isPresented: $showFormationPicker)
            }
            .sheet(isPresented: $showTutorial) {
                CourtTutorialView(isPresented: $showTutorial,
                                  primaryColor: season.primaryColorAdjusted(for: colorScheme))
            }
            .onAppear {
                if !tutorialDone && hasAnyPlayer {
                    showTutorial = true
                }
                if activeGameID == nil {
                    activeGameID = season.nextGame?.id ?? selectableGames.first?.id
                    if let game = activeGame { applyGameLineupToSlots(game) }
                }
            }
            .onChange(of: activeGameID) { _, _ in
                if let game = activeGame { applyGameLineupToSlots(game) }
            }
            .onChange(of: startingLineupFingerprint) { _, _ in
                if let game = activeGame { syncSlotsToGame(game) }
            }
        }
    }

    // MARK: - Layouts

    /// iPhone + iPad portrait — court stacked above bench
    private func portraitLayout(geo: GeometryProxy) -> some View {
        let tokenSize: CGFloat = isRegularWidth ? 80 : 62
        return VStack(spacing: 0) {
            courtCanvas(tokenSize: tokenSize)
                .padding(.horizontal, 16)
                .padding(.top, 8)
            BenchView(season: season, viewModel: viewModel, tokenSize: isRegularWidth ? 52 : 40)
                .padding(.horizontal, 16)
                .padding(.bottom, 8)
        }
    }

    /// iPad landscape — court fills the screen, with glass chrome overlaid for team name,
    /// formation picker, and bench.
    private func iPadLandscape(geo: GeometryProxy) -> some View {
        // Portrait court: cW × cH. After −90° rotation: visual_w = cH, visual_h = cW.
        // Fit to fill both axes, respecting aspect ratio.
        let cH = min(geo.size.width, geo.size.height / 0.65)
        let cW = cH * 0.65

        return ZStack(alignment: .top) {
            // Full-bleed pitch
            landscapeCourtZStack(cW: cW, cH: cH, tokenSize: 80)
                .frame(maxWidth: .infinity, maxHeight: .infinity)

            // Top chrome: team name (left) + formation chip (right)
            HStack(alignment: .top) {
                glassCapsule {
                    Text(season.name)
                        .font(.headline.weight(.semibold))
                        .lineLimit(1)
                }

                Spacer()

                Button { showFormationPicker = true } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "square.grid.2x2")
                        Text(season.selectedFormation)
                            .font(.subheadline.weight(.semibold))
                    }
                }
                .buttonStyle(.plain)
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(.ultraThinMaterial, in: Capsule())
                .overlay(Capsule().strokeBorder(Color.white.opacity(0.35), lineWidth: 0.5))
                .shadow(color: .black.opacity(0.15), radius: 6, y: 2)
            }
            .padding(.horizontal, 20)
            .padding(.top, 16)

            // Bottom chrome: glass bench strip
            VStack {
                Spacer()
                BenchView(season: season, viewModel: viewModel, tokenSize: 44)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10)
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 20))
                    .overlay(
                        RoundedRectangle(cornerRadius: 20)
                            .strokeBorder(Color.white.opacity(0.35), lineWidth: 0.5)
                    )
                    .shadow(color: .black.opacity(0.18), radius: 10, y: 3)
                    .padding(.horizontal, 12)
                    .padding(.bottom, 2)
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .ignoresSafeArea(.container, edges: .bottom)
    }

    /// iPad/Duo fully-open portrait — portrait pitch fills the full height on the left,
    /// bench runs down the right side as a glass panel.
    private func iPadPortrait(geo: GeometryProxy) -> some View {
        // Leave room at the top for the floating tab bar + status bar so the pitch and
        // the glass chips never sit behind them.
        let topInset: CGFloat = geo.safeAreaInsets.top + 88
        let bottomInset: CGFloat = 16
        let pitchH = max(geo.size.height - topInset - bottomInset, 300)
        // Widen the pitch aspect a bit to grow the court; cap so the bench keeps room
        // for two columns of 48pt tokens.
        let pitchW = min(pitchH * 0.72, geo.size.width - 160)
        let benchW = max(geo.size.width - pitchW, 150)

        return ZStack(alignment: .top) {
            HStack(spacing: 0) {
                // Court on the left
                ZStack {
                    CourtFieldView()

                    ForEach(formation.positions) { pos in
                        let slot = viewModel.slot(for: pos.key, in: season)
                        Group {
                            if let slot {
                                PositionSlotView(
                                    slot: slot,
                                    position: pos,
                                    season: season,
                                    viewModel: viewModel,
                                    tokenSize: 80
                                )
                            }
                        }
                        .position(x: pos.unitX * pitchW, y: pos.unitY * pitchH)
                    }
                }
                .frame(width: pitchW, height: pitchH)
                .dropDestination(for: DraggablePlayer.self) { items, _ in
                    guard let dragged = items.first else { return false }
                    viewModel.handleDropToBench(dragged, in: season)
                    return true
                }

                // Vertical bench on the right, glass panel
                verticalBench(tokenSize: 48)
                    .frame(width: benchW, height: pitchH)
                    .padding(.horizontal, 12)
            }
            .padding(.top, topInset)
            .padding(.bottom, bottomInset)

            // Top glass overlays on the pitch: team name + formation picker
            HStack(alignment: .top) {
                glassCapsule {
                    Text(season.name)
                        .font(.headline.weight(.semibold))
                        .lineLimit(1)
                }

                Spacer()

                Button { showFormationPicker = true } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "square.grid.2x2")
                        Text(season.selectedFormation)
                            .font(.subheadline.weight(.semibold))
                    }
                }
                .buttonStyle(.plain)
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(.ultraThinMaterial, in: Capsule())
                .overlay(Capsule().strokeBorder(Color.white.opacity(0.35), lineWidth: 0.5))
                .shadow(color: .black.opacity(0.15), radius: 6, y: 2)
            }
            .padding(.horizontal, 16)
            .padding(.top, topInset + 8)
            .frame(width: pitchW)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .toolbar(.hidden, for: .navigationBar)
        .ignoresSafeArea(.container, edges: [.top, .bottom])
    }

    /// Vertical bench strip used on iPad portrait — tap-to-select + drag-to-bench.
    private func verticalBench(tokenSize: CGFloat) -> some View {
        let players = viewModel.benchPlayers(in: season)
        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Bench")
                    .font(.headline)
                Spacer()
                Text("\(players.count)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 14)
            .padding(.top, 12)

            ScrollView(.vertical, showsIndicators: false) {
                LazyVGrid(
                    columns: [
                        GridItem(.flexible(), spacing: 12),
                        GridItem(.flexible(), spacing: 12),
                    ],
                    spacing: 14
                ) {
                    if players.isEmpty {
                        Text("No subs")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .padding(.horizontal, 14)
                            .padding(.top, 8)
                    } else {
                        ForEach(players) { player in
                            PlayerTokenView(
                                player: player,
                                sourceKey: nil,
                                isOnCourt: false,
                                isQueued: viewModel.queuedButNotActiveIDs(in: season).contains(player.id),
                                benchTokenSize: tokenSize,
                                secondaryColor: season.secondaryColorAdjusted(for: colorScheme)
                            )
                        }
                    }
                }
                .padding(.horizontal, 12)
                .padding(.bottom, 12)
            }
        }
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 20))
        .overlay(
            RoundedRectangle(cornerRadius: 20)
                .strokeBorder(Color.white.opacity(0.35), lineWidth: 0.5)
        )
        .shadow(color: .black.opacity(0.12), radius: 8, y: 2)
        .dropDestination(for: DraggablePlayer.self) { items, _ in
            guard let dragged = items.first else { return false }
            viewModel.handleDropToBench(dragged, in: season)
            return true
        }
    }

    @ViewBuilder
    private func glassCapsule<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        content()
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(.ultraThinMaterial, in: Capsule())
            .overlay(Capsule().strokeBorder(Color.white.opacity(0.35), lineWidth: 0.5))
            .shadow(color: .black.opacity(0.15), radius: 6, y: 2)
    }

    /// iPhone Duo half-open in PORTRAIT — hinge is horizontal, so the fold splits top/bottom.
    /// Landscape (rotated) pitch fills the top screen; bench + next-game live on the bottom.
    private func duoHalfOpenPortrait(geo: GeometryProxy) -> some View {
        let halfH = geo.size.height / 2
        let cH = min(geo.size.width, halfH / 0.65)
        let cW = cH * 0.65

        return VStack(spacing: 0) {
            ZStack {
                landscapeCourtWithTapOverlay(cW: cW, cH: cH, tokenSize: 64)
            }
            .frame(maxWidth: .infinity)
            .frame(height: halfH)

            Divider()

            VStack(spacing: 10) {
                HStack {
                    Text("Bench")
                        .font(.title2.bold())
                    Spacer()
                    Text(selectedBenchPlayerID == nil
                         ? "Tap a player, then tap a spot"
                         : "Tap a spot to place")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .padding(.horizontal, 20)
                .padding(.top, 16)

                tapSelectableBench(tokenSize: 60)
                    .padding(.horizontal, 16)

                nextGameCard
                    .padding(.horizontal, 16)
                    .padding(.top, 8)

                Spacer(minLength: 0)
            }
            .frame(height: halfH)
            .background(Color(.secondarySystemBackground))
        }
    }

    /// iPhone Duo half-open in LANDSCAPE — pitch in portrait on the LEFT, bench on the RIGHT
    /// (hinge is vertical, so the fold splits left/right).
    private func duoHalfOpenLandscape(geo: GeometryProxy) -> some View {
        let halfW = geo.size.width / 2

        return HStack(spacing: 0) {
            // LEFT: portrait pitch stretched to fill the entire half-screen
            ZStack {
                CourtFieldView()

                ForEach(formation.positions) { pos in
                    let slot = viewModel.slot(for: pos.key, in: season)
                    Group {
                        if let slot {
                            PositionSlotView(
                                slot: slot,
                                position: pos,
                                season: season,
                                viewModel: viewModel,
                                tokenSize: 68
                            )
                        }
                    }
                    .position(x: pos.unitX * halfW, y: pos.unitY * geo.size.height)
                }

                tapToPlaceOverlay(cW: halfW, cH: geo.size.height, tokenSize: 68)
            }
            .frame(width: halfW, height: geo.size.height)
            .dropDestination(for: DraggablePlayer.self) { items, _ in
                guard let dragged = items.first else { return false }
                viewModel.handleDropToBench(dragged, in: season)
                return true
            }

            Divider()

            // RIGHT: bench panel filling the other half
            VStack(spacing: 10) {
                HStack {
                    Text("Bench")
                        .font(.title2.bold())
                    Spacer()
                    Text(selectedBenchPlayerID == nil
                         ? "Tap a player, then tap a spot"
                         : "Tap a spot to place")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .padding(.horizontal, 20)
                .padding(.top, 20)

                tapSelectableBench(tokenSize: 68)
                    .padding(.horizontal, 16)

                nextGameCard
                    .padding(.horizontal, 16)
                    .padding(.top, 8)

                Spacer(minLength: 0)
            }
            .frame(width: halfW, height: geo.size.height)
            .background(Color(.secondarySystemBackground))
        }
    }

    // MARK: - Half-open tap-to-place (Duo only)

    /// Transparent tap targets drawn on top of each formation position when a bench player is
    /// selected in half-open mode. Tapping one places the player; tapping the same bench player
    /// again, or tapping outside, clears the selection. Only active when `isHalfOpen && selection != nil`.
    private func tapToPlaceOverlay(cW: CGFloat, cH: CGFloat, tokenSize: CGFloat) -> some View {
        ZStack {
            ForEach(formation.positions) { pos in
                Button {
                    placeSelectedPlayer(onPositionKey: pos.key)
                } label: {
                    Circle()
                        .fill(Color.yellow.opacity(0.35))
                        .overlay(
                            Circle().strokeBorder(Color.yellow, lineWidth: 3)
                        )
                        .frame(width: tokenSize + 16, height: tokenSize + 16)
                }
                .buttonStyle(.plain)
                .position(x: pos.unitX * cW, y: pos.unitY * cH)
            }
        }
        .allowsHitTesting(selectedBenchPlayerID != nil)
        .opacity(selectedBenchPlayerID != nil ? 1 : 0)
        .animation(.easeInOut(duration: 0.15), value: selectedBenchPlayerID)
    }

    private func placeSelectedPlayer(onPositionKey key: String) {
        guard let id = selectedBenchPlayerID,
              let slot = viewModel.slot(for: key, in: season) else { return }
        viewModel.handleDrop(DraggablePlayer(playerID: id, sourceKey: nil), onto: slot, in: season)
        selectedBenchPlayerID = nil
    }

    /// Tap-to-select bench row used in Duo half-open layouts instead of BenchView's drag-based row.
    private func tapSelectableBench(tokenSize: CGFloat) -> some View {
        let players = viewModel.benchPlayers(in: season)
        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Subs")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                Spacer()
                Text("\(players.count)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 12)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 14) {
                    if players.isEmpty {
                        Text("No subs — add players in the Roster tab")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .padding(.horizontal, 12)
                    } else {
                        ForEach(players) { player in
                            Button {
                                selectedBenchPlayerID =
                                    (selectedBenchPlayerID == player.id) ? nil : player.id
                            } label: {
                                VStack(spacing: 4) {
                                    PlayerPhotoView(player: player, size: tokenSize)
                                        .overlay(
                                            Circle().strokeBorder(
                                                selectedBenchPlayerID == player.id
                                                    ? Color.yellow
                                                    : player.genderColor,
                                                lineWidth: selectedBenchPlayerID == player.id ? 4 : 2
                                            )
                                        )
                                    Text(player.name.split(separator: " ").first.map(String.init) ?? player.name)
                                        .font(.caption.weight(.semibold))
                                        .lineLimit(1)
                                        .foregroundStyle(.primary)
                                }
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
            }
        }
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(.systemBackground))
                .shadow(color: .black.opacity(0.06), radius: 4, y: -2)
        )
    }

    private var nextGameCard: some View {
        Menu {
            ForEach(selectableGames) { game in
                Button {
                    activeGameID = game.id
                } label: {
                    HStack {
                        Text(gameLabel(game))
                        if activeGameID == game.id {
                            Spacer()
                            Image(systemName: "checkmark")
                        }
                    }
                }
            }
            if selectableGames.isEmpty {
                Text("No games scheduled").foregroundStyle(.secondary)
            }
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "sportscourt.fill")
                    .font(.title2)
                    .foregroundStyle(season.primaryColorAdjusted(for: colorScheme))
                    .frame(width: 36)

                if let game = activeGame {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("LINEUP FOR")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(.secondary)
                        HStack(spacing: 4) {
                            Text("vs \(game.opponentName.isEmpty ? "Opponent" : game.opponentName)")
                                .font(.body.weight(.semibold))
                                .foregroundStyle(.primary)
                            if !game.location.isEmpty {
                                Text("@ \(game.location)")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        Text(Self.nextGameDateFmt.string(from: game.date))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                } else {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("CURRENT LINEUP")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(.secondary)
                        Text("No game selected")
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(.primary)
                        Text("Schedule a game to save this lineup.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                Spacer()
                Image(systemName: "chevron.up.chevron.down")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(Color(.systemBackground))
                    .shadow(color: .black.opacity(0.06), radius: 4, y: 2)
            )
        }
        .buttonStyle(.plain)
    }

    private func gameLabel(_ game: Game) -> String {
        let opp = game.opponentName.isEmpty ? "Opponent" : game.opponentName
        return "vs \(opp) — \(Self.nextGameDateFmt.string(from: game.date))"
    }

    private static let nextGameDateFmt: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "EEE, MMM d 'at' h:mm a"
        return f
    }()

    /// Same as `landscapeCourtZStack` but also layers the half-open tap-to-place overlay
    /// INSIDE the rotated portrait frame so the yellow tap targets align with the position circles.
    private func landscapeCourtWithTapOverlay(cW: CGFloat, cH: CGFloat, tokenSize: CGFloat) -> some View {
        ZStack {
            CourtFieldView()

            ForEach(formation.positions) { pos in
                let slot = viewModel.slot(for: pos.key, in: season)
                Group {
                    if let slot {
                        PositionSlotView(
                            slot: slot,
                            position: pos,
                            season: season,
                            viewModel: viewModel,
                            tokenSize: tokenSize
                        )
                        .rotationEffect(.degrees(90))
                    }
                }
                .position(x: pos.unitX * cW, y: pos.unitY * cH)
            }

            // Tap targets sit in the same portrait coord space as the positions
            tapToPlaceOverlay(cW: cW, cH: cH, tokenSize: tokenSize)
        }
        .frame(width: cW, height: cH)
        .rotationEffect(.degrees(-90))
        .frame(width: cH, height: cW)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .shadow(color: .black.opacity(0.15), radius: 8, y: 4)
        .dropDestination(for: DraggablePlayer.self) { items, _ in
            guard let dragged = items.first else { return false }
            viewModel.handleDropToBench(dragged, in: season)
            return true
        }
    }

    /// Portrait court ZStack rotated −90° so it fills a landscape frame.
    /// Player tokens are counter-rotated +90° so names stay upright.
    private func landscapeCourtZStack(cW: CGFloat, cH: CGFloat, tokenSize: CGFloat) -> some View {
        ZStack {
            CourtFieldView()

            ForEach(formation.positions) { pos in
                let slot = viewModel.slot(for: pos.key, in: season)
                Group {
                    if let slot {
                        PositionSlotView(
                            slot: slot,
                            position: pos,
                            season: season,
                            viewModel: viewModel,
                            tokenSize: tokenSize
                        )
                        .rotationEffect(.degrees(90))  // keep token text upright
                    }
                }
                .position(x: pos.unitX * cW, y: pos.unitY * cH)
            }
        }
        .frame(width: cW, height: cH)
        .rotationEffect(.degrees(-90))
        .frame(width: cH, height: cW)   // correct layout frame after rotation
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .shadow(color: .black.opacity(0.15), radius: 8, y: 4)
        // Fallback: drop anywhere on court background returns player to bench
        .dropDestination(for: DraggablePlayer.self) { items, _ in
            guard let dragged = items.first else { return false }
            viewModel.handleDropToBench(dragged, in: season)
            return true
        }
    }

    // MARK: - Court Canvas

    private func courtCanvas(tokenSize: CGFloat) -> some View {
        GeometryReader { geo in
            ZStack {
                CourtFieldView()

                ForEach(formation.positions) { pos in
                    let slot = viewModel.slot(for: pos.key, in: season)
                    Group {
                        if let slot {
                            PositionSlotView(
                                slot: slot,
                                position: pos,
                                season: season,
                                viewModel: viewModel,
                                tokenSize: tokenSize
                            )
                        }
                    }
                    .position(
                        x: pos.unitX * geo.size.width,
                        y: pos.unitY * geo.size.height
                    )
                }
            }
        }
        .aspectRatio(0.65, contentMode: .fit)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .shadow(color: .black.opacity(0.15), radius: 8, y: 4)
        // Fallback: drop anywhere on court background returns player to bench
        .dropDestination(for: DraggablePlayer.self) { items, _ in
            guard let dragged = items.first else { return false }
            viewModel.handleDropToBench(dragged, in: season)
            return true
        }
    }

    // MARK: - Toolbar

    @ToolbarContentBuilder
    private var toolbarItems: some ToolbarContent {
        ToolbarItem(placement: .topBarLeading) {
            Button(role: .destructive) { showClearConfirm = true } label: {
                Image(systemName: "arrow.counterclockwise")
            }
        }
        ToolbarItem(placement: .topBarLeading) {
            Button { showTutorial = true } label: {
                Image(systemName: "questionmark.circle")
            }
        }
        ToolbarItem(placement: .topBarTrailing) {
            Button { showFormationPicker = true } label: {
                HStack(spacing: 4) {
                    Image(systemName: "square.grid.2x2")
                    Text(season.selectedFormation).font(.subheadline.weight(.medium))
                }
            }
        }
    }
}

private extension View {
    /// Fires `true` when the device hinge enters a partially-open posture (iPhone Duo table-top
    /// mode), `false` otherwise. No-op on iOS < 27.1.
    @ViewBuilder
    func onHalfOpenChange(_ onChange: @escaping (Bool) -> Void) -> some View {
        if #available(iOS 27.1, *) {
            self.onHingeChange { _, newContext in
                onChange(newContext.hinge?.status == .partiallyOpen)
            }
        } else {
            self
        }
    }
}
