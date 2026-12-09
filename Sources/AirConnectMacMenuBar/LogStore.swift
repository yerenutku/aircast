import Foundation

final class LogStore: ObservableObject {
    @Published private(set) var lines: [LogLine] = []

    private let maxLines = 2000
    private var nextID = 0

    func append(_ text: String, source: LogLine.Source) {
        let work = { [weak self] in
            guard let self else { return }
            self.lines.append(LogLine(id: self.nextID, date: Date(), source: source, text: text))
            self.nextID += 1
            if self.lines.count > self.maxLines {
                self.lines.removeFirst(self.lines.count - self.maxLines)
            }
        }
        if Thread.isMainThread { work() } else { DispatchQueue.main.async(execute: work) }
    }

    func clear() {
        lines.removeAll()
    }

    var allText: String {
        lines.map(\.formatted).joined(separator: "\n")
    }
}

/// Splits a pipe's output into lines; keeps itself alive via the readability handler until EOF.
final class PipeLineReader {
    private var buffer = Data()
    private let onLine: (String) -> Void

    @discardableResult
    init(pipe: Pipe, onLine: @escaping (String) -> Void) {
        self.onLine = onLine
        pipe.fileHandleForReading.readabilityHandler = { handle in
            let data = handle.availableData
            if data.isEmpty {
                handle.readabilityHandler = nil
                self.emit(self.buffer)
                self.buffer.removeAll()
            } else {
                self.consume(data)
            }
        }
    }

    private func consume(_ data: Data) {
        buffer.append(data)
        while let newline = buffer.firstIndex(of: 0x0A) {
            emit(buffer[buffer.startIndex..<newline])
            buffer.removeSubrange(buffer.startIndex...newline)
        }
    }

    private func emit(_ data: Data) {
        let line = String(decoding: data, as: UTF8.self).trimmingCharacters(in: .whitespacesAndNewlines)
        if !line.isEmpty { onLine(line) }
    }
}
