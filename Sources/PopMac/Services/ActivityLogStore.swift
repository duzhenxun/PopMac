import Foundation

@MainActor
final class ActivityLogStore: ObservableObject {
    @Published private(set) var entries: [ActivityLogEntry] = []

    private let fileURL: URL

    init() {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Application Support")
        let dir = appSupport.appendingPathComponent("PopMac", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        self.fileURL = dir.appendingPathComponent("activity-log.json")
        // Migrate legacy MacPulse log if PopMac log doesn't exist yet
        let legacyFile = appSupport.appendingPathComponent("MacPulse/activity-log.json")
        if !FileManager.default.fileExists(atPath: self.fileURL.path),
           FileManager.default.fileExists(atPath: legacyFile.path) {
            try? FileManager.default.copyItem(at: legacyFile, to: self.fileURL)
        }
        load()
    }

    func append(
        module: String,
        action: String,
        target: String,
        bytesFreed: Int64 = 0,
        succeeded: Bool = true,
        note: String = ""
    ) {
        let entry = ActivityLogEntry(
            module: module,
            action: action,
            target: target,
            bytesFreed: bytesFreed,
            succeeded: succeeded,
            note: note
        )
        entries.insert(entry, at: 0)
        if entries.count > 1000 {
            entries = Array(entries.prefix(1000))
        }
        save()
    }

    func clearAll() {
        entries.removeAll()
        save()
    }

    var totalBytesFreed: Int64 {
        entries.filter(\.succeeded).reduce(0) { $0 + $1.bytesFreed }
    }

    func exportPlainText() -> String {
        let df = DateFormatter()
        df.dateFormat = "yyyy-MM-dd HH:mm:ss"
        let header = "PopMac Cleanup & Activity Audit Log (\(entries.count) entries, Total Freed: \(ByteFormatter.string(totalBytesFreed)))\n"
        let lines = entries.map { e in
            let status = e.succeeded ? "OK" : "FAIL"
            let sizeStr = e.bytesFreed > 0 ? " | Freed: \(ByteFormatter.string(e.bytesFreed))" : ""
            let noteStr = e.note.isEmpty ? "" : " | Note: \(e.note)"
            return "[\(df.string(from: e.timestamp))] [\(e.module)] \(e.action) (\(status)) -> \(e.target)\(sizeStr)\(noteStr)"
        }
        return header + String(repeating: "=", count: 72) + "\n" + lines.joined(separator: "\n")
    }

    private func load() {
        guard let data = try? Data(contentsOf: fileURL),
              let decoded = try? JSONDecoder().decode([ActivityLogEntry].self, from: data) else {
            return
        }
        entries = decoded
    }

    private func save() {
        if let data = try? JSONEncoder().encode(entries) {
            try? data.write(to: fileURL, options: .atomic)
        }
    }
}
