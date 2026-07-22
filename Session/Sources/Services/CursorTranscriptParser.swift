import Foundation

/// Parses Cursor Agent JSONL transcripts under `~/.cursor/projects/*/agent-transcripts/`.
struct CursorTranscriptParser {
    private static let charsPerToken = 4

    func parse(
        fileURL: URL,
        projectPath: String,
        sessionId: String,
        indexStartedAt: Date?,
        title: String? = nil
    ) -> Session? {
        guard let text = try? String(contentsOf: fileURL, encoding: .utf8), !text.isEmpty else {
            return nil
        }

        let lines = text.components(separatedBy: .newlines)
        var messages: [Message] = []
        var totalChars = 0
        var firstUserText: String?

        for (index, line) in lines.enumerated() {
            guard !line.isEmpty,
                  let data = line.data(using: .utf8),
                  let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let roleRaw = json["role"] as? String,
                  let role = Message.Role(rawValue: roleRaw)
            else { continue }

            let messageObj = json["message"] as? [String: Any] ?? [:]
            let contentParts = messageObj["content"] as? [[String: Any]] ?? []
            var blocks = parseContent(contentParts)
            guard !blocks.isEmpty else { continue }

            // Unwrap Cursor <timestamp>/<user_query> wrappers into plain user text.
            if role == .user {
                blocks = blocks.map { block in
                    guard case let .text(text) = block else { return block }
                    let cleaned = Self.cleanUserQuery(text)
                    return cleaned.isEmpty ? block : .text(cleaned)
                }
            }

            let textJoined = blocks.compactMap { block -> String? in
                if case let .text(t) = block { return t }
                return nil
            }.joined(separator: "\n")
            totalChars += textJoined.count

            if role == .user, firstUserText == nil, !textJoined.isEmpty {
                firstUserText = textJoined
            }

            messages.append(Message(
                id: "\(sessionId)-\(index)",
                role: role,
                content: blocks,
                timestamp: indexStartedAt ?? .distantPast,
                model: nil,
                tokenUsage: nil,
                isUserPrompt: role == .user
            ))
        }

        guard !messages.isEmpty else { return nil }

        let modDate = (try? fileURL.resourceValues(forKeys: [.contentModificationDateKey]))
            .flatMap(\.contentModificationDate)
        let startedAt = indexStartedAt ?? modDate ?? .distantPast
        let estimatedTokens = max(1, totalChars / Self.charsPerToken)
        let resolvedTitle = title ?? firstUserText

        return Session(
            id: sessionId,
            projectPath: projectPath,
            messages: messages,
            startedAt: startedAt,
            model: nil,
            totalTokens: estimatedTokens,
            fileURL: fileURL,
            cachedTitle: resolvedTitle,
            cachedPreview: messages.first(where: { $0.role == .assistant })?.textContent,
            cachedTurnCount: messages.filter { $0.role == .user }.count,
            firstPrompt: firstUserText
        )
    }

    /// Lightweight summary for project listing without loading every tool payload deeply.
    func parseSummary(
        fileURL: URL,
        projectPath: String,
        sessionId: String,
        indexStartedAt: Date?,
        title: String? = nil
    ) -> Session? {
        guard let text = try? String(contentsOf: fileURL, encoding: .utf8), !text.isEmpty else {
            return nil
        }

        let lines = text.components(separatedBy: .newlines).filter { !$0.isEmpty }
        guard !lines.isEmpty else { return nil }

        var firstUser: String?
        var firstAssistant: String?
        var userTurns = 0
        var totalChars = 0

        for line in lines {
            guard let data = line.data(using: .utf8),
                  let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let role = json["role"] as? String,
                  let message = json["message"] as? [String: Any],
                  let content = message["content"] as? [[String: Any]]
            else { continue }

            let textParts = content.compactMap { part -> String? in
                guard (part["type"] as? String) == "text" else { return nil }
                return part["text"] as? String
            }
            let joined = textParts.joined(separator: "\n")
            totalChars += joined.count

            if role == "user" {
                userTurns += 1
                if firstUser == nil, !joined.isEmpty {
                    firstUser = Self.cleanUserQuery(joined)
                }
            } else if role == "assistant", firstAssistant == nil, !joined.isEmpty {
                firstAssistant = joined
            }
        }

        let modDate = (try? fileURL.resourceValues(forKeys: [.contentModificationDateKey]))
            .flatMap(\.contentModificationDate)
        let startedAt = indexStartedAt ?? modDate ?? .distantPast

        return Session(
            id: sessionId,
            projectPath: projectPath,
            messages: [],
            startedAt: startedAt,
            model: nil,
            totalTokens: max(1, totalChars / Self.charsPerToken),
            fileURL: fileURL,
            cachedTitle: title ?? firstUser,
            cachedPreview: firstAssistant,
            cachedTurnCount: userTurns,
            firstPrompt: firstUser
        )
    }

    private func parseContent(_ parts: [[String: Any]]) -> [ContentBlock] {
        parts.compactMap { part -> ContentBlock? in
            let type = part["type"] as? String ?? ""
            switch type {
            case "text":
                let text = part["text"] as? String ?? ""
                let cleaned = text.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !cleaned.isEmpty, cleaned != "[REDACTED]" else { return nil }
                return .text(cleaned)
            case "tool_use":
                let name = part["name"] as? String ?? "Tool"
                let id = part["id"] as? String ?? UUID().uuidString
                let inputObj = part["input"] as? [String: Any] ?? [:]
                let input = inputObj.mapValues { Self.stringifyJSONValue($0) }
                return .toolUse(ToolUse(id: id, name: name, input: input))
            default:
                return nil
            }
        }
    }

    /// Safely stringify JSON-decoded values. Never call `JSONSerialization` on
    /// bare numbers/bools/strings — that raises an ObjC exception (`try?` won't catch it).
    nonisolated private static func stringifyJSONValue(_ value: Any) -> String {
        if let s = value as? String { return s }
        if let num = value as? NSNumber {
            if CFGetTypeID(num) == CFBooleanGetTypeID() {
                return num.boolValue ? "true" : "false"
            }
            return num.stringValue
        }
        if value is NSNull { return "null" }
        guard JSONSerialization.isValidJSONObject(value),
              let data = try? JSONSerialization.data(withJSONObject: value, options: [.sortedKeys]),
              let s = String(data: data, encoding: .utf8)
        else {
            return String(describing: value)
        }
        return s
    }

    nonisolated static func cleanUserQuery(_ text: String) -> String {
        var result = text
        // Strip <timestamp>...</timestamp>
        if let regex = try? NSRegularExpression(pattern: "<timestamp>[\\s\\S]*?</timestamp>\\s*") {
            let range = NSRange(result.startIndex..., in: result)
            result = regex.stringByReplacingMatches(in: result, range: range, withTemplate: "")
        }
        // Unwrap <user_query>...</user_query>
        if let regex = try? NSRegularExpression(pattern: "<user_query>([\\s\\S]*?)</user_query>") {
            let range = NSRange(result.startIndex..., in: result)
            if let match = regex.firstMatch(in: result, range: range),
               let bodyRange = Range(match.range(at: 1), in: result) {
                result = String(result[bodyRange])
            }
        }
        return result.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
