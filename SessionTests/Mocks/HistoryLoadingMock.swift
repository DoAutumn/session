@testable import Session

final class HistoryLoadingMock: HistoryLoading, @unchecked Sendable {
    var entries: [HistoryEntry] = []

    func loadAll() -> [HistoryEntry] {
        entries
    }

    func loadSessions() -> [HistorySession] {
        var sessionMap: [String: [HistoryEntry]] = [:]
        var orphans: [HistoryEntry] = []
        for entry in entries {
            if let sid = entry.sessionId {
                sessionMap[sid, default: []].append(entry)
            } else {
                orphans.append(entry)
            }
        }
        var sessions: [HistorySession] = []
        for (sid, ses) in sessionMap {
            let sorted = ses.sorted { $0.timestamp < $1.timestamp }
            sessions.append(HistorySession(id: sid, project: sorted.first?.project ?? "", entries: sorted))
        }
        for entry in orphans {
            sessions.append(HistorySession(id: entry.id, project: entry.project, entries: [entry]))
        }
        return sessions.sorted { $0.startedAt > $1.startedAt }
    }

    func entryCount() -> Int {
        entries.count
    }

    func delete(entry: HistoryEntry) { }

    @discardableResult
    func deleteOlderThan(days: Int) -> Int { 0 }
}
