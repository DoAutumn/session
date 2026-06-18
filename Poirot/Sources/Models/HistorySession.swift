import Foundation

/// A group of history entries that belong to the same Claude Code session.
struct HistorySession: Identifiable, Hashable, Sendable {
    let id: String
    let project: String
    /// Entries sorted ascending by timestamp (oldest first).
    let entries: [HistoryEntry]

    var projectName: String {
        (project as NSString).lastPathComponent
    }

    var startedAt: Date {
        entries.first?.timestamp ?? .distantPast
    }

    var promptCount: Int { entries.count }

    var snippet: String {
        let display = entries.first?.display ?? ""
        let lines = display.components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
        return lines.prefix(3).joined(separator: " ")
    }

    nonisolated(unsafe) private static let relativeDateFormatter = RelativeDateTimeFormatter()

    var timeAgo: String {
        Self.relativeDateFormatter.localizedString(for: startedAt, relativeTo: .now)
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }

    static func == (lhs: HistorySession, rhs: HistorySession) -> Bool {
        lhs.id == rhs.id
    }
}

// MARK: - Date Grouping

extension HistorySession {
    var dateGroup: HistoryDateGroup {
        HistoryDateGroup.group(for: startedAt)
    }
}
