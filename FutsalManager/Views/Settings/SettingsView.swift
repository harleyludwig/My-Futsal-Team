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

    // Import & Export UI state
    @State private var showFileImporter = false
    @State private var exportURL: URL?
    @State private var importResultMessage: String?
    @State private var importErrorMessage: String?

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
    @State private var importExportExpanded = false
    @State private var aboutExpanded = false

    // Half-open master/detail selection
    @State private var selectedCategory: SettingsCategory = .team

    enum SettingsCategory: String, CaseIterable, Identifiable {
        case team, forms, season, importExport, display, about
        var id: String { rawValue }
        var title: String {
            switch self {
            case .team: return "Team"
            case .forms: return "Form Tracking"
            case .season: return "Season"
            case .importExport: return "Import & Export"
            case .display: return "Display"
            case .about: return "About"
            }
        }
        var icon: String {
            switch self {
            case .team: return "person.3.sequence.fill"
            case .forms: return "list.clipboard.fill"
            case .season: return "calendar.badge.clock"
            case .importExport: return "square.and.arrow.up.on.square"
            case .display: return "slider.horizontal.3"
            case .about: return "info.circle.fill"
            }
        }
    }

    init(season: Season) {
        self.season = season
        _primaryColor   = State(initialValue: season.primaryColor)
        _secondaryColor = State(initialValue: season.secondaryColor)
    }

    private var sortedTemplates: [FormTemplate] {
        (season.formTemplates ?? []).sorted { $0.sortOrder < $1.sortOrder }
    }

    var body: some View {
        HalfOpenSplit(swapInPortrait: true, alwaysSplitInLandscape: true, leadingFraction: 0.35) {
            NavigationStack {
                Form {
                    teamSection
                    formTrackingSection
                    seasonManagementSection
                    importExportSection
                    displaySection
                    aboutSection
                }
                .navigationTitle("Settings")
            }
        } leading: {
            NavigationStack {
                categoryList
                    .navigationTitle("Settings")
            }
        } trailing: {
            NavigationStack {
                selectedCategoryForm
                    .navigationTitle(selectedCategory.title)
                    .navigationBarTitleDisplayMode(.inline)
            }
        }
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
            // Share sheet for exporting the roster JSON
            .sheet(item: Binding(
                get: { exportURL.map { IdentifiableURL(url: $0) } },
                set: { exportURL = $0?.url }
            )) { wrapper in
                ExportShareSheet(url: wrapper.url)
            }
            // File picker for importing a TryoutDay or MFT JSON
            .fileImporter(
                isPresented: $showFileImporter,
                allowedContentTypes: [.json],
                allowsMultipleSelection: false
            ) { result in
                switch result {
                case .success(let urls):
                    guard let url = urls.first else { return }
                    do {
                        let summary = try TeamImporter.importPlayers(from: url, into: season, context: context)
                        importResultMessage = summary.message
                    } catch {
                        importErrorMessage = "Import failed: \(error.localizedDescription)"
                    }
                case .failure(let error):
                    importErrorMessage = "Couldn't open the file: \(error.localizedDescription)"
                }
            }
            .alert("Import Complete", isPresented: Binding(
                get: { importResultMessage != nil },
                set: { if !$0 { importResultMessage = nil } }
            )) {
                Button("OK") { importResultMessage = nil }
            } message: {
                Text(importResultMessage ?? "")
            }
            .alert("Something Went Wrong", isPresented: Binding(
                get: { importErrorMessage != nil },
                set: { if !$0 { importErrorMessage = nil } }
            )) {
                Button("OK") { importErrorMessage = nil }
            } message: {
                Text(importErrorMessage ?? "")
            }
    }

    // MARK: - Category list (half-open master)

    private var categoryList: some View {
        List {
            ForEach(SettingsCategory.allCases) { cat in
                Button {
                    selectedCategory = cat
                } label: {
                    Label(cat.title, systemImage: cat.icon)
                        .foregroundStyle(.primary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.vertical, 4)
                }
                .buttonStyle(.plain)
                .listRowBackground(
                    selectedCategory == cat
                        ? Color.accentColor.opacity(0.12)
                        : Color(.systemBackground)
                )
            }
        }
    }

    @ViewBuilder
    private var selectedCategoryForm: some View {
        Form {
            switch selectedCategory {
            case .team: teamSection
            case .forms: formTrackingSection
            case .season: seasonManagementSection
            case .importExport: importExportSection
            case .display: displaySection
            case .about: aboutSection
            }
        }
        .onAppear { expandSelectedCategory() }
        .onChange(of: selectedCategory) { _, _ in expandSelectedCategory() }
    }

    /// When the half-open detail pane shows a category, force its DisclosureGroup open
    /// so the user doesn't have to tap twice (once on the master row, once on the chevron).
    private func expandSelectedCategory() {
        switch selectedCategory {
        case .team: teamExpanded = true
        case .forms: formsExpanded = true
        case .season: seasonExpanded = true
        case .importExport: importExportExpanded = true
        case .display: displayExpanded = true
        case .about: aboutExpanded = true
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

    // MARK: - Import & Export section

    /// Import / export the current season's roster as JSON. The schema matches
    /// the TryoutDay app's export format so rosters flow both ways:
    ///   TryoutDay → MFT: bring the just-tried-out team into a new season.
    ///   MFT → TryoutDay: send last year's team back into TryoutDay as
    ///   returning players for next year's tryouts.
    private var importExportSection: some View {
        Section {
            DisclosureGroup(isExpanded: $importExportExpanded) {
                Button {
                    do {
                        exportURL = try TeamExporter.writeExport(for: season)
                    } catch {
                        importErrorMessage = "Couldn't create the export file: \(error.localizedDescription)"
                    }
                } label: {
                    Label("Export Roster to File", systemImage: "square.and.arrow.up")
                        .foregroundStyle(primary)
                }

                Button {
                    showFileImporter = true
                } label: {
                    Label("Import Roster from File", systemImage: "square.and.arrow.down")
                        .foregroundStyle(primary)
                }

                Text("Import and export use the same JSON format as the TryoutDay app, so rosters can move between both apps. Duplicates are skipped on import.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } label: {
                sectionHeader(icon: "arrow.up.arrow.down.circle", title: "Import & Export")
            }
        }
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

    // MARK: - About section (share + rate)

    private var aboutSection: some View {
        Section {
            DisclosureGroup(isExpanded: $aboutExpanded) {
                ShareLink(
                    item: AppMarketing.appStoreURL,
                    message: Text(AppMarketing.shareMessage)
                ) {
                    Label("Share My Futsal Team", systemImage: "square.and.arrow.up")
                        .foregroundStyle(primary)
                }

                Link(destination: AppMarketing.writeReviewURL) {
                    Label("Rate My Futsal Team", systemImage: "star.fill")
                        .foregroundStyle(primary)
                }
            } label: {
                sectionHeader(icon: "heart.fill", title: "Share & Rate")
            }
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

/// Wraps a URL so `.sheet(item:)` can drive the export share sheet; URL itself
/// isn't Identifiable and using its absoluteString would collide across exports.
private struct IdentifiableURL: Identifiable {
    let url: URL
    var id: String { url.absoluteString }
}
