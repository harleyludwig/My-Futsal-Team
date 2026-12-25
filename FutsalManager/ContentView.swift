import SwiftUI
import SwiftData

struct ContentView: View {
    @Query private var allSeasons: [Season]
    @Environment(\.modelContext) private var context

    @AppStorage(AppSettingKeys.colorSchemeMode) private var colorSchemeMode = "system"

    private var activeSeason: Season? {
        allSeasons.first { $0.isActive }
    }

    var body: some View {
        Group {
            if let season = activeSeason, season.onboardingComplete {
                MainTabView(season: season)
            } else {
                OnboardingView(existingSeason: activeSeason)
            }
        }
        .preferredColorScheme(
            colorSchemeMode == "light" ? .light :
            colorSchemeMode == "dark"  ? .dark  : nil
        )
    }
}

struct MainTabView: View {
    let season: Season
    @Environment(\.colorScheme) private var colorScheme
    @State private var selectedTab: Int = 0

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

            SettingsView(season: season)
                .tabItem { Label("Settings", systemImage: "gearshape.fill") }
                .tag(4)
        }
        .tint(season.primaryColorAdjusted(for: colorScheme))
        .minimizingTabBar()
        .observesHalfOpen()
    }
}
