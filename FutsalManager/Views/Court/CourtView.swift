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

    private var viewModel: CourtViewModel { CourtViewModel(context: context) }
    private var formation: Formation { Formation.named(season.selectedFormation) }
    // Regular width covers iPad, iPad in a wide Split View slot, and the
    // iPhone Duo's inner (unfolded) display — anywhere the court has room
    // for the roomier layout. Narrow Split View slots fall back to compact.
    private var isRegularWidth: Bool { hSizeClass == .regular }

    private var hasAnyPlayer: Bool {
        !((season.players ?? []).filter { !$0.isArchived }.isEmpty)
    }

    var body: some View {
        NavigationStack {
            GeometryReader { geo in
                let landscape = geo.size.width > geo.size.height
                if isRegularWidth && landscape {
                    iPadLandscape(geo: geo)
                } else {
                    portraitLayout(geo: geo)
                }
            }
            .background(Color(.systemGroupedBackground))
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

    /// iPad landscape — court rotated to fill the screen, bench at bottom
    private func iPadLandscape(geo: GeometryProxy) -> some View {
        let benchH: CGFloat = 108
        let availH          = geo.size.height - benchH

        // Portrait court: cW × cH. After −90° rotation: visual_w = cH, visual_h = cW.
        let cH = min(geo.size.width, availH / 0.65)
        let cW = cH * 0.65

        return VStack(spacing: 0) {
            ZStack {
                landscapeCourtZStack(cW: cW, cH: cH, tokenSize: 76)
            }
            .frame(maxWidth: .infinity)
            .frame(height: availH)

            BenchView(season: season, viewModel: viewModel, tokenSize: 44)
                .frame(height: benchH)
                .padding(.horizontal, 16)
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
