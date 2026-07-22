import Foundation

/// Loads Cursor Agent sessions from `~/.cursor/projects/*/agent-transcripts/`.
struct CursorSessionLoader: SessionLoading {
    let projectsPath: String

    init(projectsPath: String? = nil) {
        self.projectsPath = projectsPath ?? Self.defaultPath
    }

    var claudeProjectsPath: String { projectsPath }

    private let parser = CursorTranscriptParser()

    private static let defaultPath: String = {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent(".cursor/projects").path
    }()

    private static var chatsRoot: URL {
        FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".cursor/chats")
    }

    func discoverProjects() throws -> [Project] {
        try projectDirectoryURLs().compactMap { loadProject(at: $0) }
    }

    func projectDirectoryURLs() throws -> [URL] {
        let fm = FileManager.default
        let root = URL(fileURLWithPath: projectsPath)
        guard fm.fileExists(atPath: root.path) else { return [] }

        let contents = try fm.contentsOfDirectory(
            at: root,
            includingPropertiesForKeys: [.isDirectoryKey],
            options: [.skipsHiddenFiles]
        )

        return contents.filter { url in
            var isDir: ObjCBool = false
            guard fm.fileExists(atPath: url.path, isDirectory: &isDir), isDir.boolValue else {
                return false
            }
            // Only keep project dirs that have agent-transcripts (or legacy layout)
            let transcripts = url.appendingPathComponent("agent-transcripts")
            return fm.fileExists(atPath: transcripts.path)
        }
    }

    func loadProject(at directoryURL: URL) -> Project? {
        let fm = FileManager.default
        let slug = directoryURL.lastPathComponent
        let metaIndex = Self.loadChatMetaIndex()
        let transcriptsDir = directoryURL.appendingPathComponent("agent-transcripts")
        guard fm.fileExists(atPath: transcriptsDir.path) else {
            return nil
        }

        var sessions: [Session] = []

        // Nested Composer layout: <uuid>/<uuid>.jsonl
        if let children = try? fm.contentsOfDirectory(
            at: transcriptsDir,
            includingPropertiesForKeys: [.isDirectoryKey, .contentModificationDateKey],
            options: [.skipsHiddenFiles]
        ) {
            for child in children {
                var isDir: ObjCBool = false
                if fm.fileExists(atPath: child.path, isDirectory: &isDir), isDir.boolValue {
                    let sessionId = child.lastPathComponent
                    let jsonl = child.appendingPathComponent("\(sessionId).jsonl")
                    guard fm.fileExists(atPath: jsonl.path) else { continue }
                    let meta = metaIndex[sessionId]
                    let startedAt = meta?.updatedAt ?? meta?.createdAt
                        ?? (try? child.resourceValues(forKeys: [.contentModificationDateKey]))
                        .flatMap(\.contentModificationDate)
                    if let session = parser.parseSummary(
                        fileURL: jsonl,
                        projectPath: meta?.cwd ?? Self.decodeSlug(slug),
                        sessionId: sessionId,
                        indexStartedAt: startedAt,
                        title: meta?.title
                    ) {
                        sessions.append(session)
                    }
                } else if child.pathExtension == "txt" || child.pathExtension == "jsonl" {
                    // Legacy flat files
                    let sessionId = child.deletingPathExtension().lastPathComponent
                    let meta = metaIndex[sessionId]
                    if let session = parser.parseSummary(
                        fileURL: child,
                        projectPath: meta?.cwd ?? Self.decodeSlug(slug),
                        sessionId: sessionId,
                        indexStartedAt: meta?.updatedAt ?? meta?.createdAt,
                        title: meta?.title
                    ) {
                        sessions.append(session)
                    }
                }
            }
        }

        guard !sessions.isEmpty else { return nil }

        sessions.sort { $0.startedAt > $1.startedAt }
        let path = sessions.first?.projectPath ?? Self.decodeSlug(slug)
        let name = (path as NSString).lastPathComponent
        return Project(id: slug, name: name, path: path, sessions: sessions)
    }

    func parseSession(
        fileURL: URL,
        projectPath: String,
        sessionId: String,
        indexStartedAt: Date?,
        isSidechain: Bool
    ) -> Session? {
        _ = isSidechain
        let meta = Self.loadChatMetaIndex()[sessionId]
        return parser.parse(
            fileURL: fileURL,
            projectPath: projectPath,
            sessionId: sessionId,
            indexStartedAt: indexStartedAt ?? meta?.updatedAt ?? meta?.createdAt,
            title: meta?.title
        )
    }

    // MARK: - Meta

    private struct ChatMeta {
        let title: String?
        let cwd: String?
        let createdAt: Date?
        let updatedAt: Date?
    }

    nonisolated private static func loadChatMetaIndex() -> [String: ChatMeta] {
        let fm = FileManager.default
        let root = chatsRoot
        guard fm.fileExists(atPath: root.path),
              let enumerator = fm.enumerator(
                  at: root,
                  includingPropertiesForKeys: nil,
                  options: [.skipsHiddenFiles]
              )
        else { return [:] }

        var index: [String: ChatMeta] = [:]
        for case let url as URL in enumerator {
            guard url.lastPathComponent == "meta.json" else { continue }
            let sessionId = url.deletingLastPathComponent().lastPathComponent
            guard let data = try? Data(contentsOf: url),
                  let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
            else { continue }

            let createdMs = json["createdAtMs"] as? Double
            let updatedMs = json["updatedAtMs"] as? Double
            index[sessionId] = ChatMeta(
                title: json["title"] as? String,
                cwd: json["cwd"] as? String,
                createdAt: createdMs.map { Date(timeIntervalSince1970: $0 / 1000) },
                updatedAt: updatedMs.map { Date(timeIntervalSince1970: $0 / 1000) }
            )
        }
        return index
    }

    nonisolated static func decodeSlug(_ slug: String) -> String {
        // Users-doautumn-Desktop → /Users/doautumn/Desktop (best-effort)
        if slug.hasPrefix("Users-") || slug.hasPrefix("home-") {
            return "/" + slug.replacingOccurrences(of: "-", with: "/")
        }
        return slug
    }
}
