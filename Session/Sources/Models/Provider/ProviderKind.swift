import Foundation

enum ProviderKind: String, CaseIterable, Identifiable, Sendable {
    case claudeCode
    case cursor

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .claudeCode: String(localized: "Claude Code")
        case .cursor: String(localized: "Cursor")
        }
    }

    var provider: any ProviderDescribing {
        switch self {
        case .claudeCode: ClaudeCodeProvider()
        case .cursor: CursorProvider()
        }
    }

    var sessionLoader: any SessionLoading {
        switch self {
        case .claudeCode: SessionLoader()
        case .cursor: CursorSessionLoader()
        }
    }

    var historyLoader: any HistoryLoading {
        switch self {
        case .claudeCode: HistoryLoader()
        case .cursor: CursorHistoryLoader()
        }
    }

    static var storageKey: String { "providerKind" }

    static var current: ProviderKind {
        if let raw = UserDefaults.standard.string(forKey: storageKey),
           let kind = ProviderKind(rawValue: raw) {
            return kind
        }
        return .claudeCode
    }
}
