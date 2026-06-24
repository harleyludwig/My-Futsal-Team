import SwiftUI

struct SettingsView: View {
    let season: Season
    let monitor: SyncMonitor

    @State private var showPhotoOptions = false
    @State private var showCamera = false
    @State private var showLibrary = false
    @State private var showSeasonManager = false

    // Local @State mirrors for ColorPicker bindings
    @State private var primaryColor: Color = .blue
    @State private var secondaryColor: Color = .orange

    private static let timeFmt: DateFormatter = {
        let f = DateFormatter()
        f.dateStyle = .short
        f.timeStyle = .medium
        return f
    }()

    var body: some View {
        NavigationStack {
            Form {
                teamSection
                iCloudSection
                seasonSection
            }
            .navigationTitle("Settings")
            .onAppear(perform: syncColorsFromSeason)
            .confirmationDialog("Team Logo", isPresented: $showPhotoOptions) {
                if UIImagePickerController.isSourceTypeAvailable(.camera) {
                    Button("Take Photo") { showCamera = true }
                }
                Button("Choose from Library") { showLibrary = true }
                if season.logoData != nil {
                    Button("Remove Logo", role: .destructive) { season.logoData = nil }
                }
                Button("Cancel", role: .cancel) {}
            }
            .sheet(isPresented: $showCamera) {
                CameraPicker { data in season.logoData = data }
                    .ignoresSafeArea()
            }
            .sheet(isPresented: $showLibrary) {
                LibraryPicker { data in season.logoData = data }
                    .ignoresSafeArea()
            }
            .sheet(isPresented: $showSeasonManager) {
                SeasonManagementView(season: season)
            }
        }
    }

    // MARK: - Team Section

    private var teamSection: some View {
        Section("Team") {
            // Logo picker (tap → camera / library / remove)
            HStack {
                Spacer()
                Button { showPhotoOptions = true } label: { logoPreview }
                    .buttonStyle(.plain)
                Spacer()
            }
            .listRowBackground(Color.clear)

            // Team name
            HStack(spacing: 10) {
                Image(systemName: "shield.fill")
                    .foregroundStyle(season.primaryColor)
                TextField("Team Name", text: Binding(
                    get: { season.teamName },
                    set: { season.teamName = $0 }
                ))
                .font(.body.weight(.medium))
            }

            // Season name (inline rename)
            HStack(spacing: 10) {
                Image(systemName: "calendar")
                    .foregroundStyle(season.primaryColor)
                TextField("Season Name", text: Binding(
                    get: { season.name },
                    set: { season.name = $0 }
                ))
                .font(.body.weight(.medium))
            }

            // Primary color picker
            ColorPicker("Primary Color", selection: Binding(
                get: { primaryColor },
                set: { newValue in
                    primaryColor = newValue
                    season.primaryColorHex = newValue.toHex()
                }
            ))

            // Secondary color picker
            ColorPicker("Secondary Color", selection: Binding(
                get: { secondaryColor },
                set: { newValue in
                    secondaryColor = newValue
                    season.secondaryColorHex = newValue.toHex()
                }
            ))

            // Reset to defaults
            Button {
                season.primaryColorHex = "#0A84FF"
                season.secondaryColorHex = "#FF9500"
                syncColorsFromSeason()
            } label: {
                Label("Reset Colors to Defaults", systemImage: "arrow.counterclockwise")
            }
        }
    }

    @ViewBuilder
    private var logoPreview: some View {
        let shape = RoundedRectangle(cornerRadius: 12)
        if let data = season.logoData, let uiImage = UIImage(data: data) {
            Image(uiImage: uiImage)
                .resizable()
                .scaledToFit()
                .frame(width: 110, height: 120)
                .background(season.secondaryColor.opacity(0.08))
                .clipShape(shape)
                .overlay(shape.strokeBorder(season.primaryColor, lineWidth: 3))
        } else {
            shape
                .fill(season.secondaryColor.opacity(0.15))
                .frame(width: 110, height: 120)
                .overlay {
                    Image(systemName: "camera.fill")
                        .font(.title)
                        .foregroundStyle(season.secondaryColor)
                }
                .overlay(shape.strokeBorder(season.primaryColor, lineWidth: 3))
        }
    }

    private func syncColorsFromSeason() {
        primaryColor = season.primaryColor
        secondaryColor = season.secondaryColor
    }

    // MARK: - iCloud Section

    @ViewBuilder
    private var iCloudSection: some View {
        Section {
            HStack(spacing: 12) {
                Image(systemName: monitor.isUsingCloudKit ? "checkmark.icloud.fill" : "icloud.slash.fill")
                    .font(.title3)
                    .foregroundStyle(monitor.isUsingCloudKit ? .green : .red)
                VStack(alignment: .leading, spacing: 2) {
                    Text(monitor.isUsingCloudKit ? "Using iCloud Storage" : "Using Local Storage Only")
                        .font(.subheadline.weight(.semibold))
                    Text(monitor.isUsingCloudKit
                         ? "Data syncs between all signed-in devices."
                         : "Data stored only on this device.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        } header: {
            Text("iCloud Sync")
        }

        if monitor.isUsingCloudKit {
            Section("Sync Activity") {
                HStack {
                    if case .syncing = monitor.state {
                        ProgressView().scaleEffect(0.8).padding(.trailing, 2)
                    } else {
                        Image(systemName: stateIcon).foregroundStyle(stateColor)
                    }
                    Text(stateLabel).foregroundStyle(stateColor)
                }

                HStack {
                    Image(systemName: accountIcon).foregroundStyle(accountColor)
                    Text(monitor.accountState.label).font(.caption)
                }

                syncRow(icon: "arrow.up.icloud",   label: "Last upload",   date: monitor.lastExportAt, color: .blue)
                syncRow(icon: "arrow.down.icloud", label: "Last download", date: monitor.lastImportAt, color: .green)

                if let err = monitor.lastError {
                    HStack(alignment: .top, spacing: 8) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundStyle(.red)
                        Text(err).font(.caption).foregroundStyle(.red)
                    }
                }

                Button {
                    Task { await monitor.checkAccountStatus() }
                } label: {
                    Label("Refresh iCloud Status", systemImage: "arrow.clockwise")
                }
            }
        }
    }

    private func syncRow(icon: String, label: String, date: Date?, color: Color) -> some View {
        HStack {
            Image(systemName: icon).foregroundStyle(color).frame(width: 22)
            VStack(alignment: .leading, spacing: 1) {
                Text(label).font(.caption).foregroundStyle(.secondary)
                if let d = date {
                    Text(Self.timeFmt.string(from: d)).font(.caption.weight(.semibold))
                } else {
                    Text("Not yet").font(.caption).foregroundStyle(.secondary)
                }
            }
        }
    }

    // MARK: - Season Section

    private var seasonSection: some View {
        Section("Season") {
            Button {
                showSeasonManager = true
            } label: {
                Label("Manage Season", systemImage: "calendar.badge.clock")
            }
        }
    }

    // MARK: - Computed sync display helpers

    private var accountIcon: String {
        switch monitor.accountState {
        case .available: return "checkmark.icloud.fill"
        default:         return "xmark.icloud.fill"
        }
    }

    private var accountColor: Color {
        switch monitor.accountState {
        case .available: return .green
        default:         return .red
        }
    }

    private var stateIcon: String {
        switch monitor.state {
        case .idle:    return "icloud"
        case .syncing: return "arrow.triangle.2.circlepath.icloud"
        case .synced:  return "checkmark.icloud.fill"
        case .error:   return "exclamationmark.icloud.fill"
        }
    }

    private var stateColor: Color {
        switch monitor.state {
        case .idle:    return .secondary
        case .syncing: return .blue
        case .synced:  return .green
        case .error:   return .red
        }
    }

    private var stateLabel: String {
        switch monitor.state {
        case .idle:         return "Idle"
        case .syncing:      return "Syncing…"
        case .synced:       return "Synced"
        case .error(let e): return "Error: \(e)"
        }
    }
}
