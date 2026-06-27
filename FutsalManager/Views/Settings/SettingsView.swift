import SwiftUI
import SwiftData

struct SettingsView: View {
    let season: Season

    @Environment(\.modelContext) private var context
    @Environment(\.colorScheme) private var colorScheme

    private var primary: Color { season.primaryColorAdjusted(for: colorScheme) }
    private var secondary: Color { season.secondaryColorAdjusted(for: colorScheme) }

    // Photo / emoji picker UI state
    @State private var showPhotoOptions = false
    @State private var showCamera = false
    @State private var showLibrary = false
    @State private var showEmojiPicker = false

    // Form Tracking UI state
    @State private var showAddForm = false
    @State private var newFormName = ""
    @State private var deletingTemplate: FormTemplate?

    // Season Management UI state
    @State private var showNewSeasonChoice = false
    @State private var showSameTeamConfirm = false
    @State private var newSeasonName = ""

    // Color picker local state. Initialized from the season directly in init
    // so the first frame shows the actual stored colors, not the .blue/.orange
    // defaults flashing before .onAppear hydrates them.
    @State private var primaryColor: Color
    @State private var secondaryColor: Color

    // Display section toggles
    @AppStorage(AppSettingKeys.showTopScorers) private var showTopScorers = true
    @AppStorage(AppSettingKeys.showTopAssists) private var showTopAssists = true
    @AppStorage(AppSettingKeys.showTopGoalies) private var showTopGoalies = true
    @AppStorage(AppSettingKeys.colorSchemeMode) private var colorSchemeMode = "system"

    // Disclosure-section expanded states
    @State private var teamExpanded = true
    @State private var formsExpanded = false
    @State private var seasonExpanded = false
    @State private var displayExpanded = false
    @State private var developerExpanded = false

    // Developer section
    @State private var showSampleDataConfirm = false

    init(season: Season) {
        self.season = season
        _primaryColor   = State(initialValue: season.primaryColor)
        _secondaryColor = State(initialValue: season.secondaryColor)
    }

    private var sortedTemplates: [FormTemplate] {
        (season.formTemplates ?? []).sorted { $0.sortOrder < $1.sortOrder }
    }

    var body: some View {
        NavigationStack {
            Form {
                teamSection
                formTrackingSection
                seasonManagementSection
                displaySection
                developerSection
            }
            .navigationTitle("Settings")
            .onAppear(perform: syncColorsFromSeason)
            .confirmationDialog("Team Logo", isPresented: $showPhotoOptions) {
                if UIImagePickerController.isSourceTypeAvailable(.camera) {
                    Button("Take Photo") {
                        showCamera = true
                    }
                }
                Button("Choose from Library") { showLibrary = true }
                Button("Use an Emoji Instead") { showEmojiPicker = true }
                if season.logoData != nil || !season.emojiSymbol.isEmpty {
                    Button("Remove Image", role: .destructive) {
                        season.logoData = nil
                        season.emojiSymbol = ""
                        season.imageMode = "photo"
                        try? context.save()
                    }
                }
                Button("Cancel", role: .cancel) {}
            }
            .sheet(isPresented: $showCamera) {
                CameraPicker { data in
                    season.logoData = data
                    season.imageMode = "photo"
                    try? context.save()
                }
                .ignoresSafeArea()
            }
            .sheet(isPresented: $showLibrary) {
                LibraryPicker { data in
                    season.logoData = data
                    season.imageMode = "photo"
                    try? context.save()
                }
                .ignoresSafeArea()
            }
            .sheet(isPresented: $showEmojiPicker) {
                EmojiPickerView(season: season, isPresented: $showEmojiPicker)
            }
            .alert("Add Form", isPresented: $showAddForm) {
                TextField("Form name", text: $newFormName)
                Button("Cancel", role: .cancel) {
                    newFormName = ""
                }
                Button("Add") {
                    addFormTemplate(name: newFormName)
                    newFormName = ""
                }
            } message: {
                Text("Add a form (e.g. \"Parent Waiver\") to track for every player.")
            }
            .alert(item: $deletingTemplate) { template in
                Alert(
                    title: Text("Delete \"\(template.name)\"?"),
                    message: Text("All completion records for this form will be lost."),
                    primaryButton: .destructive(Text("Delete")) {
                        deleteFormTemplate(template)
                    },
                    secondaryButton: .cancel()
                )
            }
            .confirmationDialog("Start a New Season",
                                isPresented: $showNewSeasonChoice,
                                titleVisibility: .visible) {
                Button("Same Team") { showSameTeamConfirm = true }
                Button("New Team", role: .destructive) { startNewTeamFlow() }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("""
                Same Team — players roll over (advance grade/age) and your colors, forms, and structure stay.

                New Team — everything is wiped and you go through onboarding again.
                """)
            }
            .alert("New Season Name", isPresented: $showSameTeamConfirm) {
                TextField("e.g. Spring 2027", text: $newSeasonName)
                Button("Cancel", role: .cancel) { newSeasonName = "" }
                Button("Start Season") {
                    if !newSeasonName.trimmingCharacters(in: .whitespaces).isEmpty {
                        RosterViewModel(context: context)
                            .endSeasonSameTeam(season, newSeasonName: newSeasonName)
                        newSeasonName = ""
                    }
                }
            } message: {
                Text("Players advance and roll over. Forms and colors carry forward.")
            }
        }
    }

    // MARK: - Team Information section

    private var teamSection: some View {
        Section {
            DisclosureGroup(isExpanded: $teamExpanded) {
                // Team image
                HStack {
                    Spacer()
                    Button { showPhotoOptions = true } label: { logoPreview }
                        .buttonStyle(.plain)
                    Spacer()
                }
                .listRowBackground(Color.clear)

                // Team name
                labeledField(icon: "shield.fill", placeholder: "Team Name",
                             text: Binding(get: { season.teamName },
                                           set: { season.teamName = $0; try? context.save() }))

                // Season name
                labeledField(icon: "calendar", placeholder: "Season Name",
                             text: Binding(get: { season.name },
                                           set: { season.name = $0; try? context.save() }))

                // Primary / Secondary colors
                ColorPicker("Primary Color", selection: Binding(
                    get: { primaryColor },
                    set: { newValue in
                        primaryColor = newValue
                        season.primaryColorHex = newValue.toHex()
                        try? context.save()
                    }
                ))
                ColorPicker("Secondary Color", selection: Binding(
                    get: { secondaryColor },
                    set: { newValue in
                        secondaryColor = newValue
                        season.secondaryColorHex = newValue.toHex()
                        try? context.save()
                    }
                ))

                Button {
                    season.primaryColorHex = "#0A84FF"
                    season.secondaryColorHex = "#FF9500"
                    syncColorsFromSeason()
                    try? context.save()
                } label: {
                    Label("Reset Colors to Defaults", systemImage: "arrow.counterclockwise")
                }
            } label: {
                sectionHeader(icon: "person.crop.square.filled.and.at.rectangle",
                              title: "Team Information")
            }
        }
    }

    @ViewBuilder
    private var logoPreview: some View {
        let shape = RoundedRectangle(cornerRadius: 12)
        if season.imageMode == "emoji" && !season.emojiSymbol.isEmpty {
            shape
                .fill(secondary.opacity(0.15))
                .frame(width: 110, height: 120)
                .overlay {
                    Text(season.emojiSymbol)
                        .font(.system(size: 70))
                }
                .overlay(shape.strokeBorder(primary, lineWidth: 3))
        } else if let data = season.logoData, let uiImage = UIImage(data: data) {
            Image(uiImage: uiImage)
                .resizable()
                .scaledToFit()
                .frame(width: 110, height: 120)
                .background(secondary.opacity(0.08))
                .clipShape(shape)
                .overlay(shape.strokeBorder(primary, lineWidth: 3))
        } else {
            shape
                .fill(secondary.opacity(0.15))
                .frame(width: 110, height: 120)
                .overlay {
                    Image(systemName: "camera.fill")
                        .font(.title)
                        .foregroundStyle(secondary)
                }
                .overlay(shape.strokeBorder(primary, lineWidth: 3))
        }
    }

    private func labeledField(icon: String, placeholder: String, text: Binding<String>) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon).foregroundStyle(primary)
            TextField(placeholder, text: text).font(.body.weight(.medium))
        }
    }

    private func syncColorsFromSeason() {
        primaryColor = season.primaryColor
        secondaryColor = season.secondaryColor
    }

    // MARK: - Form Tracking section

    private var formTrackingSection: some View {
        Section {
            DisclosureGroup(isExpanded: $formsExpanded) {
                if sortedTemplates.isEmpty {
                    Text("No forms yet. Add a form to start tracking it for every player.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                ForEach(sortedTemplates) { template in
                    HStack {
                        TextField("Form name", text: Binding(
                            get: { template.name },
                            set: { template.name = $0 }
                        ))
                        Spacer()
                        Button(role: .destructive) {
                            deletingTemplate = template
                        } label: {
                            Image(systemName: "trash")
                        }
                        .buttonStyle(.plain)
                        .foregroundStyle(.red)
                    }
                }
                Button {
                    newFormName = ""
                    showAddForm = true
                } label: {
                    Label("Add Form", systemImage: "plus.circle.fill")
                        .foregroundStyle(primary)
                }
            } label: {
                sectionHeader(icon: "doc.text.fill", title: "Form Tracking")
            }
        }
    }

    private func addFormTemplate(name: String) {
        let trimmed = name.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return }
        let nextOrder = (sortedTemplates.last?.sortOrder ?? -1) + 1
        let template = FormTemplate(name: trimmed, sortOrder: nextOrder)
        template.season = season
        if season.formTemplates == nil { season.formTemplates = [] }
        season.formTemplates?.append(template)
        context.insert(template)

        // Eagerly create FormCompletion records for every active player.
        for player in (season.players ?? []).filter({ !$0.isArchived }) {
            let completion = FormCompletion(isSigned: false)
            completion.template = template
            completion.player = player
            context.insert(completion)
        }
        try? context.save()
    }

    private func deleteFormTemplate(_ template: FormTemplate) {
        season.formTemplates?.removeAll { $0.id == template.id }
        context.delete(template)
        try? context.save()
    }

    // MARK: - Season Management section

    private var seasonManagementSection: some View {
        Section {
            DisclosureGroup(isExpanded: $seasonExpanded) {
                LabeledContent("Current Season", value: season.name.isEmpty ? "—" : season.name)
                LabeledContent("Started", value: season.startDate.formatted(date: .abbreviated, time: .omitted))
                LabeledContent("Players", value: "\((season.players ?? []).filter { !$0.isArchived }.count)")

                Button {
                    showNewSeasonChoice = true
                } label: {
                    Label("Start New Season", systemImage: "calendar.badge.plus")
                        .foregroundStyle(primary)
                }
            } label: {
                sectionHeader(icon: "calendar.badge.clock", title: "Season Management")
            }
        }
    }

    private func startNewTeamFlow() {
        // Wipe everything and create a placeholder season → ContentView routes
        // to OnboardingView automatically.
        RosterViewModel(context: context).startNewTeam()
    }

    // MARK: - Display section

    private var displaySection: some View {
        Section {
            DisclosureGroup(isExpanded: $displayExpanded) {
                Toggle("Show Top Goal Scorers", isOn: $showTopScorers)
                Toggle("Show Top Assist Leaders", isOn: $showTopAssists)
                Toggle("Show Top Goalies", isOn: $showTopGoalies)

                Picker("Appearance", selection: $colorSchemeMode) {
                    Text("System").tag("system")
                    Text("Light").tag("light")
                    Text("Dark").tag("dark")
                }
            } label: {
                sectionHeader(icon: "paintbrush.fill", title: "Display")
            }
        }
    }

    // MARK: - Developer section

    /// Collapsed-by-default escape hatch for demos, screenshots, and testing.
    /// Loads a representative roster, form templates, and game schedule into
    /// the current season. Appends, doesn't replace.
    ///
    /// Remove this section + Utilities/SampleData.swift before final App Store
    /// submission if you don't want reviewers (or curious users) to see it.
    private var developerSection: some View {
        Section {
            DisclosureGroup(isExpanded: $developerExpanded) {
                Button {
                    showSampleDataConfirm = true
                } label: {
                    Label("Load Sample Data", systemImage: "wand.and.stars")
                        .foregroundStyle(primary)
                }
                Text("Adds 12 players, 3 form templates, 3 completed games, and 5 upcoming games to this season. Running twice appends — use Season Management → New Team for a clean slate.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } label: {
                sectionHeader(icon: "hammer.fill", title: "Developer")
            }
        }
        .confirmationDialog("Load Sample Data?",
                            isPresented: $showSampleDataConfirm,
                            titleVisibility: .visible) {
            Button("Load Sample Data") {
                SampleData.populate(into: season, context: context)
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Adds 12 players, 3 forms, 3 completed games, and 5 upcoming games. Existing data is preserved.")
        }
    }

    // MARK: - Reusable section header

    private func sectionHeader(icon: String, title: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: icon).foregroundStyle(primary)
            Text(title).font(.headline)
        }
    }
}

// FormTemplate needs Identifiable conformance for alert(item:) — SwiftData @Model already provides id.
extension FormTemplate {}
