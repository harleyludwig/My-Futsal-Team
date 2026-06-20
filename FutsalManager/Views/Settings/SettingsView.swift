import SwiftUI

struct SettingsView: View {
    let season: Season
    let monitor: SyncMonitor

    @State private var showSeasonManager = false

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
            .sheet(isPresented: $showSeasonManager) {
                SeasonManagementView(season: season)
            }
        }
    }

    // MARK: - Team Section

    private var teamSection: some View {
        Section("Team") {
            // Locked crest preview
            HStack {
                Spacer()
                Image("Crest")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 110, height: 120)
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
        }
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
