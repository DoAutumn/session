import Foundation
@testable import Session

final class SessionLoadingMock: SessionLoading, @unchecked Sendable {
    var projectsPath: String = "/tmp/mock-claude-projects"
    var claudeProjectsPath: String {
        get { projectsPath }
        set { projectsPath = newValue }
    }

    // MARK: - discoverProjects

    var discoverProjectsCallsCount = 0
    var discoverProjectsCalled: Bool { discoverProjectsCallsCount > 0 }
    var discoverProjectsThrowableError: (any Error)?
    var discoverProjectsReturnValue: [Project] = []
    var discoverProjectsClosure: (() throws -> [Project])?

    func discoverProjects() throws -> [Project] {
        discoverProjectsCallsCount += 1
        if let error = discoverProjectsThrowableError { throw error }
        if let closure = discoverProjectsClosure { return try closure() }
        return discoverProjectsReturnValue
    }

    func projectDirectoryURLs() throws -> [URL] {
        []
    }

    func loadProject(at directoryURL: URL) -> Project? {
        _ = directoryURL
        return nil
    }

    func parseSession(
        fileURL: URL,
        projectPath: String,
        sessionId: String,
        indexStartedAt: Date?,
        isSidechain: Bool
    ) -> Session? {
        _ = (fileURL, projectPath, sessionId, indexStartedAt, isSidechain)
        return nil
    }
}
