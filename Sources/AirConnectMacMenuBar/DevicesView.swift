import SwiftUI

struct DevicesView: View {
    @ObservedObject var bridge: AirCastProcessController
    @ObservedObject var config: ConfigXMLStore
    @State private var errorMessage: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Cast Devices").font(.title2.bold())
                Spacer()
                if bridge.isScanning {
                    ProgressView().controlSize(.small)
                    Button("Cancel Scan") { bridge.cancelScan() }
                } else {
                    Button("Rescan") { bridge.rescan() }
                }
            }

            if bridge.needsRestart && bridge.status == .running {
                HStack {
                    Image(systemName: "arrow.clockwise.circle")
                    Text("Changes take effect after the bridge restarts.")
                    Spacer()
                    Button("Restart Now") { bridge.restart() }
                }
                .padding(8)
                .background(.yellow.opacity(0.15), in: RoundedRectangle(cornerRadius: 6))
            }

            if let message = errorMessage ?? config.loadError {
                Text(message).foregroundStyle(.red)
            }

            if bridge.isScanning {
                Text(bridge.liveDiscovered.isEmpty
                     ? "Looking for devices…"
                     : "Found so far: \(bridge.liveDiscovered.joined(separator: ", "))")
                    .foregroundStyle(.secondary)
            } else if let scan = bridge.lastScan {
                if let error = scan.error {
                    Text("Last scan failed: \(error)").foregroundStyle(.red)
                } else if scan.found == 0 {
                    TroubleshootingView()
                } else {
                    Text("Last scan: \(scan.found) found, \(scan.added) new")
                        .foregroundStyle(.secondary)
                }
            }

            if config.devices.isEmpty {
                Spacer()
                Text("No devices yet. Click Rescan to look for Chromecast and Google Home devices.")
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity)
                Spacer()
            } else {
                List(config.devices) { device in
                    DeviceRow(
                        device: device,
                        onRename: { newName in apply { try config.rename(udn: device.udn, to: newName) } },
                        onToggle: { enabled in apply { try config.setEnabled(udn: device.udn, enabled) } }
                    )
                }
            }

            Text("These names are what your iPhone shows in the AirPlay menu.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding()
        .frame(minWidth: 440, minHeight: 320)
        .onAppear { config.reload() }
    }

    private func apply(_ change: () throws -> Void) {
        do {
            try change()
            errorMessage = nil
            bridge.configDidChange()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

private struct DeviceRow: View {
    let device: Device
    let onRename: (String) -> Void
    let onToggle: (Bool) -> Void

    @State private var draft = ""

    private var isDirty: Bool {
        let trimmed = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        return !trimmed.isEmpty && trimmed != device.name
    }

    var body: some View {
        HStack(alignment: .center, spacing: 10) {
            Toggle("Enabled", isOn: Binding(get: { device.enabled }, set: onToggle))
                .labelsHidden()
                .help("Show this device as an AirPlay target")
            VStack(alignment: .leading, spacing: 2) {
                TextField("AirPlay name", text: $draft)
                    .textFieldStyle(.roundedBorder)
                    .onSubmit(commit)
                Text(device.mac).font(.caption).foregroundStyle(.secondary)
            }
            if isDirty {
                Button("Save", action: commit)
                Button("Revert") { draft = device.name }
            }
        }
        .padding(.vertical, 2)
        .onAppear { draft = device.name }
        .onChange(of: device.name) { draft = $0 }
    }

    private func commit() {
        guard isDirty else { return }
        onRename(draft)
    }
}

struct TroubleshootingView: View {
    var body: some View {
        GroupBox {
            VStack(alignment: .leading, spacing: 4) {
                Label("No Chromecast devices were found", systemImage: "exclamationmark.triangle")
                    .font(.headline)
                Text("• Make sure this Mac and your Cast devices are on the same Wi-Fi network.")
                Text("• Firewall, VPN, or endpoint-security software can block device discovery (mDNS, UDP port 5353).")
                Text("• Check System Settings → Privacy & Security → Local Network and allow AirConnectMac if it's listed.")
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}
