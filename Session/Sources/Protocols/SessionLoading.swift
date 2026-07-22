import Foundation

protocol SessionLoading: Sendable {
    /// Absolute path to the provider's projects directory.
    var projectsPath: String { get }
    /// Legacy alias used by older call sites.
    var claudeProjectsPath: String { get }

    func discoverProjects() throws -> [Project]
    func projectDirectoryURLs() throws -> [URL]
    func loadProject(at directoryURL: URL) -> Project?
    func parseSession(
        fileURL: URL,
        projectPath: String,
        sessionId: String,
        indexStartedAt: Date?,
        isSidechain: Bool
    ) -> Session?
}

extension SessionLoading {
    var claudeProjectsPath: String { projectsPath }
}
