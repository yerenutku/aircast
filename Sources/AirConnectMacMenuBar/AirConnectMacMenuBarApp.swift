import AppKit
import SwiftUI

enum WindowID {
    static let devices = "devices"
    static let logs = "logs"
}

enum Prefs {
    static let autoStartBridge = "autoStartBridge"
}

final class AppModel {
    static let shared = AppModel()

    let logs = LogStore()
    let loginItem = LoginItemController()
    let config: ConfigXMLStore
    let bridge: AirCastProcessController

    private init() {
        let fileManager = FileManager.default
        let supportRoot = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        let supportDir = supportRoot.appendingPathComponent("AirConnectMac", isDirectory: true)
        // Versions up to 1.0.1 (named AirCast) kept their data in "AirCastMenuBar"; move it over once
        // so device names and settings carry across the rename.
        let legacyDir = supportRoot.appendingPathComponent("AirCastMenuBar", isDirectory: true)
        var migrated = false
        if !fileManager.fileExists(atPath: supportDir.path), fileManager.fileExists(atPath: legacyDir.path) {
            migrated = (try? fileManager.moveItem(at: legacyDir, to: supportDir)) != nil
        }
        try? fileManager.createDirectory(at: supportDir, withIntermediateDirectories: true)

        let configURL = supportDir.appendingPathComponent("config.xml")
        var seeded = false
        if !fileManager.fileExists(atPath: configURL.path),
           let seed = Bundle.main.url(forResource: "seed-config", withExtension: "xml") {
            seeded = (try? fileManager.copyItem(at: seed, to: configURL)) != nil
        }

        config = ConfigXMLStore(url: configURL)
        bridge = AirCastProcessController(logs: logs, config: config, workDir: supportDir)
        if migrated {
            logs.append("Moved settings from \(legacyDir.path) to \(supportDir.path)", source: .app)
        }
        if seeded {
            logs.append("Imported starting config.xml with \(config.devices.count) devices", source: .app)
        }
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        let autoStart = UserDefaults.standard.object(forKey: Prefs.autoStartBridge) as? Bool ?? true
        if autoStart { AppModel.shared.bridge.start() }
    }

    func applicationWillTerminate(_ notification: Notification) {
        AppModel.shared.bridge.terminateForAppQuit()
    }
}

@main
struct AirConnectMacMenuBarApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @ObservedObject private var bridge = AppModel.shared.bridge

    var body: some Scene {
        MenuBarExtra {
            MenuContentView(bridge: AppModel.shared.bridge, loginItem: AppModel.shared.loginItem)
        } label: {
            menuBarIcon
        }

        Window("Devices", id: WindowID.devices) {
            DevicesView(bridge: AppModel.shared.bridge, config: AppModel.shared.config)
        }
        .defaultSize(width: 520, height: 440)

        Window("Logs & Diagnostics", id: WindowID.logs) {
            LogViewerView(
                bridge: AppModel.shared.bridge,
                logs: AppModel.shared.logs,
                config: AppModel.shared.config,
                loginItem: AppModel.shared.loginItem
            )
        }
        .defaultSize(width: 780, height: 560)
    }

    @ViewBuilder private var menuBarIcon: some View {
        let name = bridge.isScanning ? "MenuBarDefault" : bridge.status.menuBarImageName
        if let name, let image = Self.templateImage(name) {
            Image(nsImage: image)
        } else {
            Image(systemName: "exclamationmark.triangle")
        }
    }

    /// Loads name.png plus its @2x/@3x variants from the bundle as one template image, so macOS tints it.
    private static func templateImage(_ name: String) -> NSImage? {
        guard let image = Bundle.main.image(forResource: name) else { return nil }
        image.isTemplate = true
        return image
    }
}
