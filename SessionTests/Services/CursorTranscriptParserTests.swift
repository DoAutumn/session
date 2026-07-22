import Foundation
import Testing
@testable import Session

struct CursorTranscriptParserTests {
    @Test
    func cleansUserQueryTags() {
        let raw = """
        <timestamp>Tuesday, Jul 21, 2026, 6:02 PM (UTC+8)</timestamp>
        <user_query>Hello Cursor world</user_query>
        """
        let cleaned = CursorTranscriptParser.cleanUserQuery(raw)
        #expect(cleaned == "Hello Cursor world")
    }

    @Test
    func parsesJSONLTranscript() throws {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("cursor-parser-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }

        let sessionId = "11111111-1111-1111-1111-111111111111"
        let file = dir.appendingPathComponent("\(sessionId).jsonl")
        let jsonl = """
        {"role":"user","message":{"content":[{"type":"text","text":"<user_query>Test prompt</user_query>"}]}}
        {"role":"assistant","message":{"content":[{"type":"text","text":"Hello"},{"type":"tool_use","id":"t1","name":"Read","input":{"path":"/tmp/a.swift"}}]}}
        """
        try jsonl.write(to: file, atomically: true, encoding: .utf8)

        let parser = CursorTranscriptParser()
        let session = try #require(parser.parse(
            fileURL: file,
            projectPath: "/Users/test/Demo",
            sessionId: sessionId,
            indexStartedAt: Date(timeIntervalSince1970: 1_700_000_000),
            title: "Demo Title"
        ))

        #expect(session.id == sessionId)
        #expect(session.cachedTitle == "Demo Title" || session.title.contains("Test") || session.title == "Demo Title")
        #expect(session.messages.count == 2)
        #expect(session.messages[0].role == .user)
        #expect(session.messages[1].toolBlocks.count == 1)
        #expect(session.messages[1].toolBlocks[0].name == "Read")
    }

    @Test
    func parsesToolUseWithNumericAndNestedInputWithoutCrashing() throws {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("cursor-parser-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }

        let sessionId = "22222222-2222-2222-2222-222222222222"
        let file = dir.appendingPathComponent("\(sessionId).jsonl")
        // Numbers/bools/arrays as tool input values used to abort via JSONSerialization.
        let jsonl = """
        {"role":"assistant","message":{"content":[{"type":"tool_use","id":"t1","name":"Shell","input":{"command":"ls","timeout":30,"background":false,"args":["-la","/tmp"],"meta":{"nested":1}}}]}}
        """
        try jsonl.write(to: file, atomically: true, encoding: .utf8)

        let parser = CursorTranscriptParser()
        let session = try #require(parser.parse(
            fileURL: file,
            projectPath: "/tmp",
            sessionId: sessionId,
            indexStartedAt: nil
        ))

        #expect(session.messages.count == 1)
        let tool = try #require(session.messages[0].toolBlocks.first)
        #expect(tool.name == "Shell")
        #expect(tool.input["timeout"] == "30")
        #expect(tool.input["background"] == "false")
        #expect(tool.input["args"]?.contains("-la") == true)
    }

    @Test
    func providerKindSessionLoaderPaths() {
        let cursor = ProviderKind.cursor.sessionLoader
        #expect(cursor.projectsPath.contains(".cursor/projects"))
        let claude = ProviderKind.claudeCode.sessionLoader
        #expect(claude.projectsPath.contains(".claude/projects"))
    }
}
