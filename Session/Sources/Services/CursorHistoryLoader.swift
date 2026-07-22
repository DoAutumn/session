import Foundation

/// Builds history entries from Cursor `prompt_history.json` files under `~/.cursor/chats/`.
struct CursorHistoryLoader: HistoryLoading {
    private let chatsRoot: URL

    init(chatsRoot: URL? = nil) {
        self.chatsRoot = chatsRoot
            ?? FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".cursor/chats")
    }

    func loadAll() -> [HistoryEntry] {
        loadSessions().flatMap(\.entries).sorted { $0.timestamp > $1.timestamp }
    }

    func loadSessions() -> [HistorySession] {
        let fm = FileManager.default
        guard fm.fileExists(atPath: chatsRoot.path),
              let enumerator = fm.enumerator(
                  at: chatsRoot,
                  includingPropertiesForKeys: nil,
                  options: [.skipsHiddenFiles]
              )
        else { return [] }

        var sessions: [HistorySession] = []

        for case let url as URL in enumerator {
            guard url.lastPathComponent == "prompt_history.json" else { continue }
            let sessionDir = url.deletingLastPathComponent()
            let sessionId = sessionDir.lastPathComponent
            let metaURL = sessionDir.appendingPathComponent("meta.json")

            var project = ""
            var title: String?
            var baseDate = Date.distantPast
            if let data = try? Data(contentsOf: metaURL),
               let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
                project = (json["cwd"] as? String) ?? ""
                title = json["title"] as? String
                if let ms = json["updatedAtMs"] as? Double {
                    baseDate = Date(timeIntervalSince1970: ms / 1000)
                } else if let ms = json["createdAtMs"] as? Double {
                    baseDate = Date(timeIntervalSince1970: ms / 1000)
                }
            }

            guard let data = try? Data(contentsOf: url),
                  let prompts = try? JSONSerialization.jsonObject(with: data) as? [String],
                  !prompts.isEmpty
            else { continue }

            let entries: [HistoryEntry] = prompts.enumerated().map { index, prompt in
                let display = prompt.isEmpty ? (title ?? String(localized: "Untitled")) : prompt
                // Spread older prompts slightly earlier for stable ordering
                let ts = baseDate.addingTimeInterval(TimeInterval(index - prompts.count))
                return HistoryEntry(
                    id: "\(sessionId)-\(index)",
                    display: display,
                    pastedContents: [:],
                    timestamp: ts,
                    project: project,
                    sessionId: sessionId
                )
            }

            sessions.append(HistorySession(id: sessionId, project: project, entries: entries))
        }

        return sessions.sorted { $0.startedAt > $1.startedAt }
    }

    func entryCount() -> Int {
        loadAll().count
    }

    func delete(entry: HistoryEntry) {
        // Cursor history is read-only in Session for now.
        _ = entry
    }

    @discardableResult
    func deleteOlderThan(days: Int) -> Int {
        _ = days
        return 0
    }
}
