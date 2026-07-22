import Foundation

struct Message: Identifiable, Hashable {
    let id: String
    let role: Role
    let content: [ContentBlock]
    let timestamp: Date
    let model: String?
    let tokenUsage: TokenUsage?
    /// True only when the user message originated from a raw string in the JSONL
    /// (i.e., the user actually typed this). False for system-injected content
    /// (skill bodies, interrupt notices, tool results, etc.).
    let isUserPrompt: Bool

    init(
        id: String,
        role: Role,
        content: [ContentBlock],
        timestamp: Date,
        model: String?,
        tokenUsage: TokenUsage?,
        isUserPrompt: Bool = false
    ) {
        self.id = id
        self.role = role
        self.content = content
        self.timestamp = timestamp
        self.model = model
        self.tokenUsage = tokenUsage
        self.isUserPrompt = isUserPrompt
    }

    enum Role: String, Codable {
        case user
        case assistant
        case system
    }

    var textContent: String {
        content
            .compactMap { block in
                if case let .text(text) = block {
                    return text
                }
                return nil
            }
            .joined(separator: "\n")
    }

    var toolBlocks: [ToolUse] {
        content.compactMap { block in
            if case let .toolUse(tool) = block {
                return tool
            }
            return nil
        }
    }

    var toolResultBlocks: [ToolResult] {
        content.compactMap { block in
            if case let .toolResult(result) = block {
                return result
            }
            return nil
        }
    }
}

enum ContentBlock: Hashable {
    case text(String)
    case toolUse(ToolUse)
    case toolResult(ToolResult)
    case thinking(String)
}

struct ToolUse: Identifiable, Hashable {
    let id: String
    let name: String
    let input: [String: String]

    var filePath: String? {
        input["file_path"] ?? input["path"]
    }

    var command: String? { input["command"] }
    var isBash: Bool { name == "Bash" }
    var isEdit: Bool { name == "Edit" }
    var oldString: String? { input["old_string"] }
    var newString: String? { input["new_string"] }
    var hasDiffData: Bool { isEdit && oldString != nil && newString != nil }
}

struct ToolResult: Identifiable, Hashable {
    let id: String
    let toolUseId: String
    let content: String
    let isError: Bool
}

// MARK: - Content Segments

extension Message {
    enum ContentSegment: Equatable {
        case text(String)
        case tools([ToolUse])
        case thinking(String)
    }

    var textAndToolSegments: [ContentSegment] {
        var segments: [ContentSegment] = []
        var currentTexts: [String] = []
        var currentTools: [ToolUse] = []

        for block in content {
            switch block {
            case let .text(text):
                if !currentTools.isEmpty {
                    segments.append(.tools(currentTools))
                    currentTools = []
                }
                currentTexts.append(text)
            case let .toolUse(tool):
                if !currentTexts.isEmpty {
                    segments.append(.text(currentTexts.joined(separator: "\n")))
                    currentTexts = []
                }
                currentTools.append(tool)
            case let .thinking(text):
                if !currentTexts.isEmpty {
                    segments.append(.text(currentTexts.joined(separator: "\n")))
                    currentTexts = []
                }
                if !currentTools.isEmpty {
                    segments.append(.tools(currentTools))
                    currentTools = []
                }
                segments.append(.thinking(text))
            case .toolResult:
                break
            }
        }

        if !currentTexts.isEmpty {
            segments.append(.text(currentTexts.joined(separator: "\n")))
        }
        if !currentTools.isEmpty {
            segments.append(.tools(currentTools))
        }

        return segments
    }
}

struct TokenUsage: Hashable {
    let input: Int
    let output: Int

    var total: Int { input + output }

    var formatted: String {
        let total = Double(total)
        if total >= 1000 {
            return String(format: "%.1fk", total / 1000)
        }
        return "\(self.total)"
    }
}
