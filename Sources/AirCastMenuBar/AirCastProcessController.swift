import Foundation
import Darwin

/// Runs the bundled aircast binary: the long-lived bridge, plus short-lived `-i` discovery scans.
final class AirCastProcessController: ObservableObject {
    @Published private(set) var status: AirCastStatus = .stopped
    @Published private(set) var isScanning = false
    @Published private(set) var liveDiscovered: [String] = []
    @Published private(set) var lastScan: ScanResult?
    @Published private(set) var startedAt: Date?
    @Published private(set) var lastExitCode: Int32?
    @Published private(set) var pid: Int32?
    @Published private(set) var needsRestart = false

    static let scanDuration: TimeInterval = 20
    static let crashWindow: TimeInterval = 120
    static let maxCrashesInWindow = 3

    let logs: LogStore
    let config: ConfigXMLStore
    let workDir: URL

    private var bridge: Process?
    private var scan: Process?
    private var stopRequested = false
    private var restartAfterStop = false
    private var scanCancelled = false
    private var scanTimeout: DispatchWorkItem?
    private var pendingRestart: DispatchWorkItem?
    private var recentCrashes: [Date] = []

    private static let rendererPattern = try! NSRegularExpression(pattern: #"adding renderer \((.+) - [0-9.]+:\d+\)"#)

    init(logs: LogStore, config: ConfigXMLStore, workDir: URL) {
        self.logs = logs
        self.config = config
        self.workDir = workDir
    }

    var binaryURL: URL? {
        Bundle.main.url(forAuxiliaryExecutable: "aircast")
    }

    // MARK: Bridge

    func start() {
        guard bridge == nil else { return }
        pendingRestart?.cancel()
        pendingRestart = nil
        guard let process = makeProcess(arguments: ["-x", config.url.path, "-Z", "-k"], source: .aircast) else { return }
        process.terminationHandler = { [weak self] finished in
            DispatchQueue.main.async { self?.bridgeDidExit(finished) }
        }

        stopRequested = false
        liveDiscovered = []
        do {
            try process.run()
        } catch {
            fail("Could not launch aircast: \(error.localizedDescription)")
            return
        }
        bridge = process
        pid = process.processIdentifier
        startedAt = Date()
        needsRestart = false
        status = .running
        logs.append("Started aircast (pid \(process.processIdentifier)) with \(config.url.path)", source: .app)
    }

    func stop() {
        if let restart = pendingRestart {
            restart.cancel()
            pendingRestart = nil
            status = .stopped
            logs.append("Automatic restart cancelled", source: .app)
        }
        guard let process = bridge else { return }
        stopRequested = true
        process.terminate()
        let pid = process.processIdentifier
        DispatchQueue.main.asyncAfter(deadline: .now() + 3) { [weak self] in
            if self?.bridge === process, process.isRunning { kill(pid, SIGKILL) }
        }
    }

    func restart() {
        if bridge == nil {
            start()
        } else {
            restartAfterStop = true
            stop()
        }
    }

    func configDidChange() {
        if bridge != nil { needsRestart = true }
    }

    /// Called from applicationWillTerminate, so it must block until the children are gone.
    func terminateForAppQuit() {
        pendingRestart?.cancel()
        scan?.terminate()
        guard let process = bridge else { return }
        stopRequested = true
        process.terminate()
        let deadline = Date().addingTimeInterval(1.5)
        while process.isRunning && Date() < deadline { usleep(50_000) }
        if process.isRunning { kill(process.processIdentifier, SIGKILL) }
    }

    private func bridgeDidExit(_ process: Process) {
        guard bridge === process else { return }
        bridge = nil
        pid = nil
        startedAt = nil
        lastExitCode = process.terminationStatus

        if stopRequested {
            status = .stopped
            logs.append("aircast stopped", source: .app)
        } else {
            let reason = process.terminationReason == .uncaughtSignal
                ? String(cString: strsignal(process.terminationStatus))
                : "exit code \(process.terminationStatus)"
            scheduleAutoRestart(after: reason)
        }
        stopRequested = false

        if restartAfterStop {
            restartAfterStop = false
            start()
        }
    }

    /// aircast itself occasionally aborts after running for days, so recover unless it is crash-looping.
    private func scheduleAutoRestart(after reason: String) {
        let now = Date()
        recentCrashes = recentCrashes.filter { now.timeIntervalSince($0) < Self.crashWindow } + [now]
        logs.append("aircast quit unexpectedly (\(reason)). Crash reports: ~/Library/Logs/DiagnosticReports", source: .app)

        guard recentCrashes.count <= Self.maxCrashesInWindow else {
            fail("aircast keeps crashing (\(reason)); automatic restart stopped")
            return
        }

        let delay = 2 * recentCrashes.count
        status = .error("aircast crashed (\(reason)); restarting in \(delay)s")
        let restart = DispatchWorkItem { [weak self] in
            guard let self else { return }
            self.pendingRestart = nil
            self.logs.append("Restarting aircast automatically", source: .app)
            self.start()
        }
        pendingRestart = restart
        DispatchQueue.main.asyncAfter(deadline: .now() + .seconds(delay), execute: restart)
    }

    // MARK: Scanning

    func rescan() {
        guard scan == nil else { return }
        let scanFile = workDir.appendingPathComponent("scan.xml")
        try? FileManager.default.removeItem(at: scanFile)

        guard let process = makeProcess(arguments: ["-i", scanFile.path, "-Z", "-k"], source: .scan) else { return }
        process.terminationHandler = { [weak self] finished in
            DispatchQueue.main.async { self?.scanDidExit(finished, file: scanFile) }
        }

        liveDiscovered = []
        scanCancelled = false
        do {
            try process.run()
        } catch {
            lastScan = ScanResult(finishedAt: Date(), found: 0, added: 0, error: error.localizedDescription)
            logs.append("Could not start scan: \(error.localizedDescription)", source: .app)
            return
        }
        scan = process
        isScanning = true
        logs.append("Scanning for Cast devices (\(Int(Self.scanDuration))s)…", source: .app)

        // aircast -i may keep running; it writes the file as devices appear, so stopping it after a fixed window is safe.
        let timeout = DispatchWorkItem { if process.isRunning { process.terminate() } }
        scanTimeout = timeout
        DispatchQueue.main.asyncAfter(deadline: .now() + Self.scanDuration, execute: timeout)
    }

    func cancelScan() {
        guard let process = scan else { return }
        scanCancelled = true
        process.terminate()
    }

    private func scanDidExit(_ process: Process, file: URL) {
        scanTimeout?.cancel()
        scanTimeout = nil
        scan = nil
        isScanning = false

        if scanCancelled {
            scanCancelled = false
            logs.append("Scan cancelled", source: .app)
            return
        }

        guard FileManager.default.fileExists(atPath: file.path) else {
            lastScan = ScanResult(finishedAt: Date(), found: 0, added: 0, error: nil)
            logs.append("Scan finished: no devices found", source: .app)
            return
        }

        do {
            let result = try config.merge(scannedFile: file)
            lastScan = ScanResult(finishedAt: Date(), found: result.found, added: result.added, error: nil)
            logs.append("Scan finished: \(result.found) found, \(result.added) new", source: .app)
            if result.added > 0 { configDidChange() }
        } catch {
            lastScan = ScanResult(finishedAt: Date(), found: 0, added: 0, error: error.localizedDescription)
            logs.append("Scan result could not be merged: \(error.localizedDescription)", source: .app)
        }
    }

    // MARK: Helpers

    private func makeProcess(arguments: [String], source: LogLine.Source) -> Process? {
        guard let binary = binaryURL else {
            fail("aircast binary is missing from the app bundle")
            return nil
        }
        let process = Process()
        process.executableURL = binary
        process.arguments = arguments
        process.currentDirectoryURL = workDir
        process.standardInput = FileHandle.nullDevice

        let out = Pipe()
        let err = Pipe()
        process.standardOutput = out
        process.standardError = err
        for pipe in [out, err] {
            PipeLineReader(pipe: pipe) { [weak self] line in
                self?.logs.append(line, source: source)
                self?.observeDiscovery(line)
            }
        }
        return process
    }

    private func observeDiscovery(_ line: String) {
        let range = NSRange(line.startIndex..., in: line)
        guard let match = Self.rendererPattern.firstMatch(in: line, range: range),
              let nameRange = Range(match.range(at: 1), in: line) else { return }
        let name = String(line[nameRange])
        DispatchQueue.main.async { [weak self] in
            guard let self, !self.liveDiscovered.contains(name) else { return }
            self.liveDiscovered.append(name)
        }
    }

    private func fail(_ message: String) {
        status = .error(message)
        logs.append(message, source: .app)
    }
}
