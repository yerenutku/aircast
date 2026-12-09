import Foundation

enum ConfigError: LocalizedError {
    case missingRoot
    case deviceNotFound(String)

    var errorDescription: String? {
        switch self {
        case .missingRoot: return "config.xml has no root element"
        case .deviceNotFound(let udn): return "Device \(udn) is not in config.xml"
        }
    }
}

/// Reads and edits aircast's config.xml in place, touching only the elements being changed.
final class ConfigXMLStore: ObservableObject {
    @Published private(set) var devices: [Device] = []
    @Published private(set) var loadError: String?

    let url: URL

    init(url: URL) {
        self.url = url
        reload()
    }

    var exists: Bool { FileManager.default.fileExists(atPath: url.path) }

    func reload() {
        guard exists else {
            devices = []
            loadError = nil
            return
        }
        do {
            devices = Self.devices(in: try Self.open(url))
            loadError = nil
        } catch {
            devices = []
            loadError = "Could not read config.xml: \(error.localizedDescription)"
        }
    }

    func rename(udn: String, to newName: String) throws {
        let trimmed = newName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        try mutateDevice(udn: udn) { Self.setChild($0, "name", trimmed) }
    }

    func setEnabled(udn: String, _ enabled: Bool) throws {
        try mutateDevice(udn: udn) { Self.setChild($0, "enabled", enabled ? "1" : "0") }
    }

    /// Appends devices from a scan that aren't already configured; existing entries and custom names are left alone.
    func merge(scannedFile: URL) throws -> (found: Int, added: Int) {
        let scanned = Self.deviceElements(in: try Self.open(scannedFile))

        guard exists else {
            try FileManager.default.copyItem(at: scannedFile, to: url)
            reload()
            return (scanned.count, scanned.count)
        }

        let doc = try Self.open(url)
        guard let root = doc.rootElement() else { throw ConfigError.missingRoot }
        let known = Set(Self.deviceElements(in: doc).compactMap { Self.child($0, "udn") })

        var added = 0
        for element in scanned {
            guard let udn = Self.child(element, "udn"), !known.contains(udn),
                  let copy = element.copy() as? XMLElement else { continue }
            root.addChild(XMLNode.text(withStringValue: "\n") as! XMLNode)
            root.addChild(copy)
            added += 1
        }

        if added > 0 {
            try backup()
            try write(doc)
        }
        reload()
        return (scanned.count, added)
    }

    private func mutateDevice(udn: String, _ change: (XMLElement) -> Void) throws {
        let doc = try Self.open(url)
        guard let element = Self.deviceElements(in: doc).first(where: { Self.child($0, "udn") == udn }) else {
            throw ConfigError.deviceNotFound(udn)
        }
        change(element)
        try backup()
        try write(doc)
        reload()
    }

    private func backup() throws {
        let backupURL = url.appendingPathExtension("bak")
        try? FileManager.default.removeItem(at: backupURL)
        try FileManager.default.copyItem(at: url, to: backupURL)
    }

    private func write(_ doc: XMLDocument) throws {
        try doc.xmlData(options: []).write(to: url, options: .atomic)
    }

    private static func open(_ url: URL) throws -> XMLDocument {
        try XMLDocument(contentsOf: url, options: [.nodePreserveWhitespace])
    }

    private static func deviceElements(in doc: XMLDocument) -> [XMLElement] {
        doc.rootElement()?.elements(forName: "device") ?? []
    }

    private static func child(_ element: XMLElement, _ name: String) -> String? {
        element.elements(forName: name).first?.stringValue?.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func setChild(_ element: XMLElement, _ name: String, _ value: String) {
        if let existing = element.elements(forName: name).first {
            existing.stringValue = value
        } else {
            element.addChild(XMLElement(name: name, stringValue: value))
        }
    }

    private static func devices(in doc: XMLDocument) -> [Device] {
        deviceElements(in: doc).compactMap { element in
            guard let udn = child(element, "udn") else { return nil }
            return Device(
                udn: udn,
                name: child(element, "name") ?? "(unnamed)",
                mac: child(element, "mac") ?? "",
                enabled: child(element, "enabled") != "0"
            )
        }
    }
}
