import SwiftUI
import SwiftData

struct PlayerDetailView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context

    let season: Season
    var editingPlayer: Player?

    @State private var name = ""
    @State private var trackingValue: Int = 0
    @State private var gender = "Boy"
    @State private var photoData: Data?
    @State private var jerseyNumber = ""
    @State private var parentPhone = ""
    @State private var showPhotoOptions = false
    @State private var showCamera = false
    @State private var showLibrary = false

    private var isEditing: Bool { editingPlayer != nil }
    private var isValid: Bool { !name.trimmingCharacters(in: .whitespaces).isEmpty }

    /// Sorted form templates for this season.
    private var sortedTemplates: [FormTemplate] {
        (season.formTemplates ?? []).sorted { $0.sortOrder < $1.sortOrder }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Photo") {
                    HStack {
                        Spacer()
                        Button { showPhotoOptions = true } label: { photoPreview }
                        Spacer()
                    }
                    .listRowBackground(Color.clear)
                }

                Section("Player Info") {
                    TextField("Full Name", text: $name)
                        .textContentType(.name)

                    HStack {
                        Text("#")
                            .foregroundStyle(.secondary)
                        TextField("Jersey Number", text: $jerseyNumber)
                            .keyboardType(.numberPad)
                    }

                    Picker(season.trackingLabel, selection: $trackingValue) {
                        ForEach(Array(season.trackingBounds), id: \.self) { v in
                            Text(season.formatTrackingValue(v)).tag(v)
                        }
                    }

                    if season.isCoed {
                        Picker("Gender", selection: $gender) {
                            Text("Boy").tag("Boy")
                            Text("Girl").tag("Girl")
                        }
                        .pickerStyle(.segmented)
                    }
                }

                Section("Parent Contact") {
                    HStack {
                        Image(systemName: "phone.fill")
                            .foregroundStyle(.secondary)
                            .frame(width: 20)
                        TextField("Parent Phone Number", text: $parentPhone)
                            .textContentType(.telephoneNumber)
                            .keyboardType(.phonePad)
                    }
                }

                formsSection
            }
            .navigationTitle(isEditing ? "Edit Player" : "Add Player")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(isEditing ? "Save" : "Add") { save() }
                        .disabled(!isValid)
                }
            }
            .onAppear { populate() }
            .confirmationDialog("Add Photo", isPresented: $showPhotoOptions) {
                if UIImagePickerController.isSourceTypeAvailable(.camera) {
                    Button("Take Photo") { showCamera = true }
                }
                Button("Choose from Library") { showLibrary = true }
                if photoData != nil {
                    Button("Remove Photo", role: .destructive) { photoData = nil }
                }
                Button("Cancel", role: .cancel) {}
            }
            .sheet(isPresented: $showCamera) {
                CameraPicker { data in photoData = data }
                    .ignoresSafeArea()
            }
            .sheet(isPresented: $showLibrary) {
                LibraryPicker { data in photoData = data }
                    .ignoresSafeArea()
            }
        }
    }

    // MARK: - Forms Section

    @ViewBuilder
    private var formsSection: some View {
        if sortedTemplates.isEmpty {
            Section {
                HStack(spacing: 8) {
                    Image(systemName: "info.circle")
                        .foregroundStyle(.secondary)
                    Text("Set up the forms you track in **Settings → Form Tracking**.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            } header: {
                Text("Forms")
            }
        } else if let editingPlayer {
            Section("Forms") {
                ForEach(sortedTemplates) { template in
                    Toggle(template.name, isOn: bindingForCompletion(template, on: editingPlayer))
                        .tint(.green)
                }
                Text("Set up which forms you track in Settings → Form Tracking.")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        } else {
            // When adding a new player, forms will be created as the player is inserted.
            // Show the form names as info but no toggles (they're all false by default).
            Section("Forms") {
                ForEach(sortedTemplates) { template in
                    HStack {
                        Image(systemName: "square")
                            .foregroundStyle(.secondary)
                        Text(template.name)
                        Spacer()
                    }
                }
                Text("Form status can be set once the player is created.")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
    }

    /// Returns a Binding<Bool> for the FormCompletion matching the given template on a player.
    /// If no completion record exists yet, creates one on-demand.
    private func bindingForCompletion(_ template: FormTemplate, on player: Player) -> Binding<Bool> {
        Binding(
            get: {
                (player.formCompletions ?? [])
                    .first(where: { $0.template?.id == template.id })?
                    .isSigned ?? false
            },
            set: { newValue in
                if let existing = (player.formCompletions ?? [])
                    .first(where: { $0.template?.id == template.id }) {
                    existing.isSigned = newValue
                    existing.signedAt = newValue ? Date() : nil
                } else {
                    let c = FormCompletion(isSigned: newValue)
                    c.template = template
                    c.player = player
                    context.insert(c)
                }
            }
        )
    }

    // MARK: - Photo Preview

    @ViewBuilder
    private var photoPreview: some View {
        let color = season.isCoed
            ? (gender == "Girl" ? Color.pink : Color.blue)
            : season.primaryColor
        if let data = photoData, let uiImage = UIImage(data: data) {
            Image(uiImage: uiImage)
                .resizable()
                .scaledToFill()
                .frame(width: 80, height: 80)
                .clipShape(Circle())
                .overlay(Circle().strokeBorder(color, lineWidth: 3))
        } else {
            Circle()
                .fill(color.opacity(0.1))
                .frame(width: 80, height: 80)
                .overlay {
                    Image(systemName: "camera.fill")
                        .font(.title2)
                        .foregroundStyle(color)
                }
        }
    }

    // MARK: - Populate / Save

    private func populate() {
        if let player = editingPlayer {
            name = player.name
            // Clamp trackingValue to the current season's bounds — a player
            // edited after the coach switched tracking mode (e.g. Grade → Age)
            // may have a stored value outside the new range, which would
            // render the Picker blank. Snap to the season's default in that case.
            trackingValue = season.trackingBounds.contains(player.trackingValue)
                ? player.trackingValue
                : season.defaultTrackingValue
            gender = player.gender
            photoData = player.photoData
            jerseyNumber = player.jerseyNumber
            parentPhone = player.parentPhone
        } else {
            // Defaults for new player.
            trackingValue = season.defaultTrackingValue
            switch season.teamType {
            case "Boys":  gender = "Boy"
            case "Girls": gender = "Girl"
            default:      gender = "Boy"
            }
        }
    }

    private func save() {
        if let player = editingPlayer {
            player.name = name
            player.trackingValue = trackingValue
            player.gender = gender
            player.photoData = photoData
            player.jerseyNumber = jerseyNumber
            player.parentPhone = parentPhone
        } else {
            let vm = RosterViewModel(context: context)
            vm.addPlayer(
                name: name,
                trackingValue: trackingValue,
                gender: gender,
                photoData: photoData,
                jerseyNumber: jerseyNumber,
                parentPhone: parentPhone,
                to: season
            )
        }
        dismiss()
    }
}
