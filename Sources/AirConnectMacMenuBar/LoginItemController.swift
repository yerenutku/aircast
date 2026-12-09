import AppKit
import Foundation
import ServiceManagement

final class LoginItemController: ObservableObject {
    @Published private(set) var status: SMAppService.Status = .notRegistered
    @Published private(set) var lastError: String?

    private var menuObserver: NSObjectProtocol?

    init() {
        refresh()
        // The user can approve or remove the item in System Settings at any time, so re-read the
        // status whenever the menu bar menu opens.
        menuObserver = NotificationCenter.default.addObserver(
            forName: NSMenu.didBeginTrackingNotification, object: nil, queue: .main
        ) { [weak self] _ in self?.refresh() }
    }

    var isEnabled: Bool { status == .enabled }
    var needsApproval: Bool { status == .requiresApproval }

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

        // The toggle lives in a menu, so report problems once the menu has closed.
        if let lastError {
            DispatchQueue.main.async { Self.showFailure(lastError, enabling: enabled) }
        } else if enabled && status == .requiresApproval {
            // macOS wants the user to allow it in Login Items; take them straight there.
            SMAppService.openSystemSettingsLoginItems()
        }
    }

    func openLoginItemsSettings() {
        SMAppService.openSystemSettingsLoginItems()
    }

    private static func showFailure(_ message: String, enabling: Bool) {
        let alert = NSAlert()
        alert.alertStyle = .warning
        alert.messageText = enabling ? "Couldn't turn on Launch at Login" : "Couldn't turn off Launch at Login"
        var info = message
        if enabling && !Bundle.main.bundlePath.hasPrefix("/Applications/") {
            info += "\n\nMove AirConnectMac to the Applications folder, open it from there and try again."
        }
        info += "\n\nYou can also manage it in System Settings → General → Login Items."
        alert.informativeText = info
        alert.addButton(withTitle: "OK")
        alert.addButton(withTitle: "Open Login Items")
        NSApp.activate(ignoringOtherApps: true)
        if alert.runModal() == .alertSecondButtonReturn {
            SMAppService.openSystemSettingsLoginItems()
        }
    }
}
