import Foundation

/// Indicates whether a config item comes from global, project, or plugin scope.
enum ConfigScope: String, Sendable {
    case global // ~/.claude/
    case project // <project>/.claude/
    case plugin // ~/.claude/plugins/…
}
