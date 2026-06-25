import SwiftUI
import SwiftData

/// Five-step wizard shown to coaches on first launch (or after they pick
/// "New Team" from Season Management). Creates the active Season and marks
/// onboardingComplete = true on the final step.
struct OnboardingView: View {
    /// When the user picks "New Team" mid-app, the existing season is still
    /// active but flagged onboardingComplete = false. We fill it in instead
    /// of creating a brand-new one.
    let existingSeason: Season?

    @Environment(\.modelContext) private var context

    @State private var step: Int
    @State private var seasonName: String
    @State private var teamType: String
    @State private var trackingMode: String
    @State private var teamName: String
    @State private var primaryColor: Color
    @State private var secondaryColor: Color

    @Environment(\.colorScheme) private var colorScheme

    /// Hydrate @State from the placeholder Season if present, so that
    /// backgrounding the app mid-wizard and relaunching doesn't lose typed
    /// input. The placeholder is created by `RosterViewModel.startNewTeam()`
    /// or persists across launches when onboarding hasn't completed yet.
    init(existingSeason: Season?) {
        self.existingSeason = existingSeason
        let defaultPrimary   = Color(hex: "#0A84FF") ?? .blue
        let defaultSecondary = Color(hex: "#FF9500") ?? .orange
        _step          = State(initialValue: 0)
        _seasonName    = State(initialValue: existingSeason?.name ?? "")
        _teamName      = State(initialValue: existingSeason?.teamName ?? "")
        _teamType      = State(initialValue: existingSeason?.teamType.isEmpty == false
                                            ? existingSeason!.teamType : "Co-ed")
        _trackingMode  = State(initialValue: existingSeason?.trackingMode.isEmpty == false
                                            ? existingSeason!.trackingMode : "Grade")
        // Colors: use the season's stored hex if set, otherwise the defaults.
        _primaryColor = State(initialValue:
            existingSeason.flatMap { Color(hex: $0.primaryColorHex) } ?? defaultPrimary)
        _secondaryColor = State(initialValue:
            existingSeason.flatMap { Color(hex: $0.secondaryColorHex) } ?? defaultSecondary)
    }

    /// Adjusted variant of the user's primary pick for UI chrome that needs
    /// to remain visible against the current background. The literal user
    /// pick is still used inside the preview card so the coach sees exactly
    /// what they're choosing.
    private var primaryUI: Color { primaryColor.adjustedForContrast(against: colorScheme) }

    private let totalSteps = 5

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                progressBar
                    .padding(.horizontal)
                    .padding(.top, 8)

                TabView(selection: $step) {
                    welcomeStep.tag(0)
                    seasonNameStep.tag(1)
                    teamTypeStep.tag(2)
                    trackingModeStep.tag(3)
                    identityStep.tag(4)
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                .animation(.easeInOut, value: step)

                navigationButtons
                    .padding()
            }
            .background(Color(.systemGroupedBackground))
        }
    }

    // MARK: - Progress bar

    private var progressBar: some View {
        HStack(spacing: 6) {
            ForEach(0..<totalSteps, id: \.self) { i in
                Capsule()
                    .fill(i <= step ? primaryUI : Color(.systemGray4))
                    .frame(height: 6)
            }
        }
        .animation(.easeInOut, value: step)
    }

    // MARK: - Steps

    private var welcomeStep: some View {
        VStack(spacing: 24) {
            Spacer()
            Image(systemName: "figure.soccer")
                .font(.system(size: 90))
                .foregroundStyle(primaryUI)

            Text("Welcome to Futsal Manager")
                .font(.largeTitle.bold())
                .multilineTextAlignment(.center)

            Text("Let's get your team set up. It only takes a minute.")
                .font(.title3)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
            Spacer()
            Spacer()
        }
        .padding(.horizontal)
    }

    private var seasonNameStep: some View {
        VStack(spacing: 24) {
            Spacer()
            Text("Name your season")
                .font(.largeTitle.bold())
                .multilineTextAlignment(.center)
            Text("Pick something memorable like \"Spring 2027\" or \"Fall League\".")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)

            TextField("Season name", text: $seasonName)
                .textFieldStyle(.roundedBorder)
                .font(.title3)
                .padding(.horizontal, 32)
                .submitLabel(.next)
                .onSubmit { if canContinue { advance() } }
            Spacer()
            Spacer()
        }
    }

    private var teamTypeStep: some View {
        VStack(spacing: 24) {
            Spacer()
            Text("Who's on the team?")
                .font(.largeTitle.bold())
                .multilineTextAlignment(.center)
            Text("This affects whether boy/girl markings appear on the roster.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)

            VStack(spacing: 12) {
                radioCard(title: "Boys",  subtitle: "All-boys team",           value: "Boys",  binding: $teamType)
                radioCard(title: "Girls", subtitle: "All-girls team",          value: "Girls", binding: $teamType)
                radioCard(title: "Co-ed", subtitle: "Mixed — show gender",     value: "Co-ed", binding: $teamType)
            }
            .padding(.horizontal, 24)
            Spacer()
        }
    }

    private var trackingModeStep: some View {
        VStack(spacing: 24) {
            Spacer()
            Text("How do you track player age?")
                .font(.largeTitle.bold())
                .multilineTextAlignment(.center)
            Text("Some leagues use grade level, others use age or birth year.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)

            VStack(spacing: 12) {
                radioCard(title: "Grade",      subtitle: "Grades 1–12",          value: "Grade",     binding: $trackingMode)
                radioCard(title: "Age",        subtitle: "Ages 4–18",            value: "Age",       binding: $trackingMode)
                radioCard(title: "Birth Year", subtitle: birthYearRangeSubtitle, value: "BirthYear", binding: $trackingMode)
            }
            .padding(.horizontal, 24)
            Spacer()
        }
    }

    private var identityStep: some View {
        ScrollView {
            VStack(spacing: 20) {
                Text("Team identity")
                    .font(.largeTitle.bold())
                Text("Name your team and pick its colors.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)

                TextField("Team name", text: $teamName)
                    .textFieldStyle(.roundedBorder)
                    .font(.title3)
                    .padding(.horizontal, 24)

                VStack(spacing: 12) {
                    ColorPicker("Primary Color", selection: $primaryColor)
                    ColorPicker("Secondary Color", selection: $secondaryColor)
                }
                .padding(.horizontal, 24)
                .padding(.vertical, 12)
                .background(
                    RoundedRectangle(cornerRadius: 12)
                        .fill(Color(.systemBackground))
                )
                .padding(.horizontal, 16)

                // Preview
                VStack(spacing: 8) {
                    Text("Preview")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                    RoundedRectangle(cornerRadius: 16)
                        .fill(secondaryColor.opacity(0.15))
                        .frame(width: 140, height: 150)
                        .overlay {
                            Image(systemName: "soccerball")
                                .font(.system(size: 64))
                                .foregroundStyle(secondaryColor)
                        }
                        .overlay(RoundedRectangle(cornerRadius: 16)
                            .strokeBorder(primaryColor, lineWidth: 3))
                    Text(teamName.isEmpty ? "Your Team" : teamName)
                        .font(.title2.bold())
                }
                .padding(.top, 8)
            }
            .padding(.vertical, 16)
        }
    }

    // MARK: - Reusable radio card

    private func radioCard(title: String, subtitle: String, value: String, binding: Binding<String>) -> some View {
        let selected = binding.wrappedValue == value
        return Button {
            binding.wrappedValue = value
        } label: {
            HStack(spacing: 14) {
                Image(systemName: selected ? "largecircle.fill.circle" : "circle")
                    .font(.title3)
                    .foregroundStyle(selected ? primaryUI : Color.secondary)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.headline)
                    Text(subtitle).font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
            }
            .padding()
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color(.systemBackground))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .strokeBorder(selected ? primaryUI : Color.clear, lineWidth: 2)
                    )
                    .shadow(color: .black.opacity(0.05), radius: 3, y: 1)
            )
        }
        .buttonStyle(.plain)
    }

    // MARK: - Navigation buttons

    private var navigationButtons: some View {
        HStack(spacing: 12) {
            if step > 0 {
                Button("Back") {
                    withAnimation { step -= 1 }
                }
                .buttonStyle(.bordered)
                .controlSize(.large)
            }

            Spacer()

            Button(step == totalSteps - 1 ? "Done" : "Continue") {
                if step == totalSteps - 1 {
                    finish()
                } else {
                    advance()
                }
            }
            .tint(primaryUI)
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .disabled(!canContinue)
        }
    }

    // MARK: - Logic

    private var canContinue: Bool {
        switch step {
        case 1: return !seasonName.trimmingCharacters(in: .whitespaces).isEmpty
        case 4: return !teamName.trimmingCharacters(in: .whitespaces).isEmpty
        default: return true
        }
    }

    private func advance() {
        withAnimation { step = min(step + 1, totalSteps - 1) }
    }

    private var birthYearRangeSubtitle: String {
        let y = Calendar.current.component(.year, from: Date())
        return "Birth years \(y - 25)–\(y - 4)"
    }

    /// Final-step commit: either fill in an existing not-yet-complete Season
    /// (when "New Team" was just picked) or create a fresh one.
    private func finish() {
        let season: Season
        if let existing = existingSeason {
            season = existing
            season.name = seasonName
        } else {
            season = Season(name: seasonName)
            context.insert(season)
        }

        season.teamName = teamName
        season.teamType = teamType
        season.trackingMode = trackingMode
        season.primaryColorHex = primaryColor.toHex()
        season.secondaryColorHex = secondaryColor.toHex()
        season.isActive = true
        season.onboardingComplete = true

        // Seed lineup slots for the default formation if they aren't there yet.
        if (season.lineupSlots ?? []).isEmpty {
            season.lineupSlots = []
            for pos in Formation.balanced.positions {
                let slot = LineupSlot(positionKey: pos.key, season: season)
                context.insert(slot)
                season.lineupSlots?.append(slot)
            }
        }

        try? context.save()
    }
}
