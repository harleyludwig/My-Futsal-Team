import Foundation
import CoreData
import CloudKit
import Observation

@MainActor
@Observable
final class SyncMonitor {
    enum State {
        case idle, syncing, synced, error(String)
    }

    enum AccountState {
        case unknown, available, notSignedIn, restricted, error(String)

        var label: String {
            switch self {
            case .unknown:          return "Checking…"
            case .available:        return "Connected"
            case .notSignedIn:      return "Not signed in to iCloud"
            case .restricted:       return "iCloud Restricted"
            case .error(let msg):   return "Error: \(msg)"
            }
        }
    }

    // Storage mode — set at init, never changes
    let isUsingCloudKit: Bool
    let cloudKitFailReason: String?

    private(set) var state: State = .idle
    private(set) var accountState: AccountState = .unknown

    // Separate timestamps for each sync direction
    private(set) var lastImportAt: Date? = nil   // data pulled FROM iCloud
    private(set) var lastExportAt: Date? = nil   // data pushed TO iCloud
    private(set) var lastSetupAt:  Date? = nil   // CloudKit schema setup

    private(set) var lastError: String? = nil

    private var timeoutTask: Task<Void, Never>?
    private var resetTask:   Task<Void, Never>?

    init(isUsingCloudKit: Bool, cloudKitFailReason: String? = nil) {
        self.isUsingCloudKit = isUsingCloudKit
        self.cloudKitFailReason = cloudKitFailReason

        guard isUsingCloudKit else { return }   // no CloudKit — don't watch notifications

        NotificationCenter.default.addObserver(
            forName: NSPersistentCloudKitContainer.eventChangedNotification,
            object: nil,
            queue: nil
        ) { [weak self] notification in
            guard let event = notification.userInfo?[NSPersistentCloudKitContainer.eventNotificationUserInfoKey]
                    as? NSPersistentCloudKitContainer.Event else { return }

            let ended     = event.endDate != nil
            let succeeded = event.succeeded
            let errMsg    = event.error?.localizedDescription
            let eventType = event.type

            Task { @MainActor [weak self, ended, succeeded, errMsg, eventType] in
                guard let self else { return }

                if !ended {
                    // Sync operation started
                    self.state = .syncing
                    self.resetTask?.cancel()
                    self.startSyncTimeout()
                } else if succeeded {
                    // Sync operation completed successfully
                    self.timeoutTask?.cancel()
                    let now = Date()
                    switch eventType {
                    case .setup:
                        self.lastSetupAt = now
                    case .import:
                        self.lastImportAt = now
                    case .export:
                        self.lastExportAt = now
                    @unknown default:
                        break
                    }
                    self.state = .synced
                    self.lastError = nil
                    self.scheduleReset()
                } else {
                    // Sync operation failed
                    self.timeoutTask?.cancel()
                    self.lastError = errMsg ?? "Unknown sync error"
                    self.state = .error("Sync failed")
                    self.scheduleReset()
                }
            }
        }

        Task { await checkAccountStatus() }
    }

    func checkAccountStatus() async {
        guard isUsingCloudKit else {
            accountState = .error("Local storage only")
            return
        }
        do {
            let status = try await CKContainer(identifier: "iCloud.com.futsalmanager.FutsalManager").accountStatus()
            switch status {
            case .available:                accountState = .available
            case .noAccount:                accountState = .notSignedIn
            case .restricted:               accountState = .restricted
            case .couldNotDetermine:        accountState = .error("Could not determine")
            case .temporarilyUnavailable:   accountState = .error("Temporarily unavailable")
            @unknown default:               accountState = .error("Unknown")
            }
        } catch {
            accountState = .error(error.localizedDescription)
        }
    }

    private func startSyncTimeout() {
        timeoutTask?.cancel()
        timeoutTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(60))
            guard !Task.isCancelled else { return }
            await MainActor.run {
                if case .syncing = self?.state {
                    self?.state = .error("Timed out")
                    self?.lastError = "Sync started but no completion received after 60s"
                    self?.scheduleReset()
                }
            }
        }
    }

    private func scheduleReset() {
        resetTask?.cancel()
        resetTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(8))
            guard !Task.isCancelled else { return }
            await MainActor.run { self?.state = .idle }
        }
    }
}
