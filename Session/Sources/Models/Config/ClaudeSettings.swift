import Foundation

struct ClaudeSettings: Codable, Sendable {
    let permissions: Permissions?
    let enabledPlugins: [String: Bool]?
    let model: String?

    struct Permissions: Codable, Sendable {
        let allow: [String]?
        let deny: [String]?
    }
}
