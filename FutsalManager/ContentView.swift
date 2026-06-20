import SwiftUI
import SwiftData

struct ContentView: View {
    let isUsingCloudKit: Bool
    let cloudKitFailReason: String?

    @Query private var allSeasons: [Season]
    @Environment(\.modelContext) private var context

    private var activeSeason: Season? {
        allSeasons.first { $0.isActive }
    }

    var body: some View {
        if let season = activeSeason {
            MainTabView(season: season,
                        isUsingCloudKit: isUsingCloudKit,
                        cloudKitFailReason: cloudKitFailReason)
        } else {
            StartSeasonView()
        }
    }
}

struct MainTabView: View {
    let season: Season
    @State private var syncMonitor: SyncMonitor
    @State private var selectedTab: Int = 0

    init(season: Season, isUsingCloudKit: Bool, cloudKitFailReason: String?) {
        self.season = season
        _syncMonitor = State(wrappedValue: SyncMonitor(
            isUsingCloudKit: isUsingCloudKit,
            cloudKitFailReason: cloudKitFailReason
        ))
    }

    var body: some View {
        TabView(selection: $selectedTab) {
            HomeView(season: season, selectedTab: $selectedTab)
                .tabItem { Label("Home", systemImage: "house.fill") }
                .tag(0)

            CourtView(season: season)
                .tabItem { Label("Court", systemImage: "figure.soccer") }
                .tag(1)

            RosterView(season: season)
                .tabItem { Label("Roster", systemImage: "person.3") }
                .tag(2)

            ScheduleView(season: season)
                .tabItem { Label("Schedule", systemImage: "calendar") }
                .tag(3)

            SettingsView(season: season, monitor: syncMonitor)
                .tabItem { Label("Settings", systemImage: "gearshape.fill") }
                .tag(4)
        }
        .tint(season.primaryColor)
    }
}

// MARK: - Start Season

struct StartSeasonView: View {
    @Environment(\.modelContext) private var context
    @State private var errorMessage: String?

    var body: some View {
        VStack(spacing: 24) {
            Image(systemName: "figure.soccer")
                .font(.system(size: 60))
                .foregroundStyle(.green)

            Text("Futsal Manager")
                .font(.largeTitle.bold())

            if let errorMessage {
                Text(errorMessage)
                    .font(.caption)
                    .foregroundStyle(.red)
                    .padding(.horizontal)
                    .multilineTextAlignment(.center)
            }

            Button("Start Season 1") {
                createSeason()
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
        }
    }

    private func createSeason() {
        let season = Season(name: "Season 1")
        season.isActive = true
        context.insert(season)

        season.lineupSlots = []
        for pos in Formation.balanced.positions {
            let slot = LineupSlot(positionKey: pos.key, season: season)
            context.insert(slot)
            season.lineupSlots?.append(slot)
        }

        do {
            try context.save()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
