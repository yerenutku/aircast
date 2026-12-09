import AppKit
import SwiftUI

struct LogViewerView: View {
    @ObservedObject var bridge: AirCastProcessController
    @ObservedObject var logs: LogStore
    @ObservedObject var config: ConfigXMLStore
    @ObservedObject var loginItem: LoginItemController
    @State private var filter = ""

    private var filteredLines: [LogLine] {
        filter.isEmpty ? logs.lines : logs.lines.filter { $0.text.localizedCaseInsensitiveContains(filter) }
    }

    private var showTroubleshooting: Bool {
        if case .error = bridge.status { return true }
        if let scan = bridge.lastScan, scan.error == nil, scan.found == 0 { return true }
        return false
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            GroupBox("Diagnostics") {
                VStack(alignment: .leading, spacing: 4) {
                    row("Bridge", bridge.status.title)
                    row("Process ID", bridge.pid.map(String.init) ?? "–")
                    row("Running since", bridge.startedAt.map { $0.formatted(date: .omitted, time: .standard) } ?? "–")
                    row("Last exit code", bridge.lastExitCode.map(String.init) ?? "–")
                    row("Devices in config", "\(config.devices.count)")
                    row("Last scan", lastScanText)
                    row("Launch at login", loginItem.lastError ?? loginItem.statusText)
                    HStack {
                        row("Config file", config.url.path)
                        Button("Show in Finder") {
                            NSWorkspace.shared.activateFileViewerSelecting([config.url])
                        }
                        .disabled(!config.exists)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }

            if showTroubleshooting {
                TroubleshootingView()
            }

            HStack {
                TextField("Filter log", text: $filter)
                    .textFieldStyle(.roundedBorder)
                Button("Copy All") {
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(logs.allText, forType: .string)
                }
                Button("Clear") { logs.clear() }
            }

            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 1) {
                        ForEach(filteredLines) { line in
                            Text(line.formatted)
                                .font(.system(.caption, design: .monospaced))
                                .foregroundStyle(line.source == .app ? Color.accentColor : Color.primary)
                                .textSelection(.enabled)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .id(line.id)
                        }
                    }
                    .padding(6)
                }
                .background(Color(nsColor: .textBackgroundColor))
                .onChange(of: logs.lines.last?.id) { _ in
                    if let last = filteredLines.last { proxy.scrollTo(last.id, anchor: .bottom) }
                }
            }
        }
        .padding()
        .frame(minWidth: 560, minHeight: 400)
        .onAppear { loginItem.refresh() }
    }

    private var lastScanText: String {
        guard let scan = bridge.lastScan else { return bridge.isScanning ? "Scanning…" : "Not run yet" }
        let time = scan.finishedAt.formatted(date: .omitted, time: .standard)
        if let error = scan.error { return "\(time): failed (\(error))" }
        return "\(time): \(scan.found) found, \(scan.added) new"
    }

    private func row(_ label: String, _ value: String) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(label).foregroundStyle(.secondary).frame(width: 130, alignment: .leading)
            Text(value).textSelection(.enabled)
        }
    }
}
