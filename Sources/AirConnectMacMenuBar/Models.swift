import Foundation

enum AirCastStatus: Equatable {
    case stopped
    case running
    case error(String)

    var title: String {
        switch self {
        case .stopped: return "Stopped"
        case .running: return "Running"
        case .error(let message): return message
        }
    }

    /// Menu bar artwork in Contents/Resources (MenuBar*.png, 1x/2x/3x). Errors keep an SF Symbol so they stand out.
    var menuBarImageName: String? {
        switch self {
        case .running: return "MenuBarActive"
        case .stopped: return "MenuBarInactive"
        case .error: return nil
        }
    }
}

struct Device: Identifiable, Equatable {
    let udn: String
    var name: String
    var mac: String
    var enabled: Bool

    var id: String { udn }
}

struct LogLine: Identifiable {
    enum Source: String {
        case aircast, scan, app
    }

    let id: Int
    let date: Date
    let source: Source
    let text: String

    private static let timeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm:ss"
        return formatter
    }()

    var formatted: String {
        "\(Self.timeFormatter.string(from: date)) [\(source.rawValue)] \(text)"
    }
}

struct ScanResult {
    let finishedAt: Date
    let found: Int
    let added: Int
    let error: String?
}
