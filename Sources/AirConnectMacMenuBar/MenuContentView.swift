import AppKit
import SwiftUI

struct MenuContentView: View {
    @ObservedObject var bridge: AirCastProcessController
    @ObservedObject var loginItem: LoginItemController
    @AppStorage(Prefs.autoStartBridge) private var autoStart = true
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        Text("AirConnectMac: \(bridge.status.title)")
        if bridge.isScanning {
            Text("Scanning for devices…")
        }

        if bridge.status == .running {
            Button("Stop Bridge") { bridge.stop() }
        } else {
            Button("Start Bridge") { bridge.start() }
        }
        if bridge.needsRestart {
            Button("Restart to Apply Changes") { bridge.restart() }
        }
        Button(bridge.isScanning ? "Scanning…" : "Rescan Devices") { bridge.rescan() }
            .disabled(bridge.isScanning)

        Divider()

        Button("Devices…") { show(WindowID.devices) }
        Button("Logs & Diagnostics…") { show(WindowID.logs) }

        Divider()

        Toggle("Launch at Login", isOn: Binding(
            get: { loginItem.isEnabled },
            set: { loginItem.setEnabled($0) }
        ))
        if loginItem.needsApproval {
            Button("Allow Launch at Login in System Settings…") { loginItem.openLoginItemsSettings() }
        }
        Toggle("Start Bridge When App Opens", isOn: $autoStart)

        Divider()

        Button("Quit AirConnectMac") { NSApp.terminate(nil) }
            .keyboardShortcut("q")
    }

    private func show(_ id: String) {
        // Accessory (menu-bar-only) apps don't come to the front on their own.
        NSApp.activate(ignoringOtherApps: true)
        openWindow(id: id)
    }
}
