import Foundation
import ServiceManagement

final class LoginItemController: ObservableObject {
    @Published private(set) var status: SMAppService.Status = .notRegistered
    @Published private(set) var lastError: String?

    init() {
        refresh()
    }

    var isEnabled: Bool { status == .enabled }

    var statusText: String {
        switch status {
        case .enabled: return "On"
        case .requiresApproval: return "Needs approval in System Settings → General → Login Items"
        case .notRegistered: return "Off"
        case .notFound: return "Unavailable (move the app to /Applications)"
        @unknown default: return "Unknown"
        }
    }

    func refresh() {
        status = SMAppService.mainApp.status
    }

    func setEnabled(_ enabled: Bool) {
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
            lastError = nil
        } catch {
            lastError = error.localizedDescription
        }
        refresh()
    }
}
