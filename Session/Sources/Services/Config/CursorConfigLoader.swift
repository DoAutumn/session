import Foundation

enum CursorConfigLoader {
    nonisolated private static var cursorDir: URL {
        FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".cursor")
    }

    // MARK: - Skills

    /// Cursor built-in skills plus user skills under `~/.claude/skills` (also available to the agent CLI).
    nonisolated static func loadSkills() -> [ClaudeSkill] {
        var results = loadSkillsFrom(
            dir: cursorDir.appendingPathComponent("skills-cursor"),
            idPrefix: "cursor"
        )
        // User-authored Claude skills are also discoverable by Cursor agents.
        results += loadSkillsFrom(
            dir: FileManager.default.homeDirectoryForCurrentUser
                .appendingPathComponent(".claude/skills"),
            idPrefix: "claude"
        )
        // Optional user skills under ~/.cursor/skills
        results += loadSkillsFrom(
            dir: cursorDir.appendingPathComponent("skills"),
            idPrefix: "cursor-user"
        )

        var seen = Set<String>()
        return results.filter { skill in
            seen.insert(skill.name.lowercased()).inserted
        }
        .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    nonisolated private static func loadSkillsFrom(dir: URL, idPrefix: String) -> [ClaudeSkill] {
        guard let entries = try? FileManager.default.contentsOfDirectory(
            at: dir, includingPropertiesForKeys: [.isDirectoryKey]
        ) else { return [] }

        return entries.compactMap { folder -> ClaudeSkill? in
            var isDir: ObjCBool = false
            guard FileManager.default.fileExists(atPath: folder.path, isDirectory: &isDir),
                  isDir.boolValue
            else { return nil }
            let skillFile = folder.appendingPathComponent("SKILL.md")
            guard let content = try? String(contentsOf: skillFile, encoding: .utf8) else { return nil }
            let parsed = FrontmatterParser.parse(content)
            let folderName = folder.lastPathComponent
            return ClaudeSkill(
                id: "\(idPrefix)-\(folderName)",
                name: parsed.metadata["name"] ?? folderName,
                description: parsed.metadata["description"] ?? "",
                model: parsed.metadata["model"],
                allowedTools: parsed.metadata["allowed-tools"],
                body: parsed.body,
                filePath: skillFile.path,
                scope: .global
            )
        }
    }

    // MARK: - Commands

    /// Slash commands from `~/.claude/commands` (and optional `~/.cursor/commands`).
    nonisolated static func loadCommands() -> [ClaudeCommand] {
        var results = loadCommandsFrom(
            dir: FileManager.default.homeDirectoryForCurrentUser
                .appendingPathComponent(".claude/commands"),
            idPrefix: "claude"
        )
        results += loadCommandsFrom(
            dir: cursorDir.appendingPathComponent("commands"),
            idPrefix: "cursor"
        )

        var seen = Set<String>()
        return results.filter { command in
            seen.insert(command.name.lowercased()).inserted
        }
        .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    nonisolated private static func loadCommandsFrom(dir: URL, idPrefix: String) -> [ClaudeCommand] {
        guard let files = try? FileManager.default.contentsOfDirectory(
            at: dir, includingPropertiesForKeys: nil
        ) else { return [] }

        return files
            .filter { $0.pathExtension == "md" && $0.lastPathComponent != "README.md" }
            .compactMap { url -> ClaudeCommand? in
                guard let content = try? String(contentsOf: url, encoding: .utf8) else { return nil }
                let parsed = FrontmatterParser.parse(content)
                let filename = url.deletingPathExtension().lastPathComponent
                return ClaudeCommand(
                    id: "\(idPrefix)-\(filename)",
                    name: "/\(filename)",
                    description: parsed.metadata["description"] ?? "",
                    model: parsed.metadata["model"],
                    argumentHint: parsed.metadata["argument-hint"],
                    allowedTools: parsed.metadata["allowed-tools"],
                    outputStyle: parsed.metadata["output-style"],
                    body: parsed.body,
                    filePath: url.path,
                    scope: .global
                )
            }
    }

    // MARK: - MCP

    nonisolated static func loadMCPServers() -> [MCPServer] {
        let projectsRoot = cursorDir.appendingPathComponent("projects")
        guard let projects = try? FileManager.default.contentsOfDirectory(
            at: projectsRoot, includingPropertiesForKeys: [.isDirectoryKey], options: [.skipsHiddenFiles]
        ) else { return [] }

        var seen = Set<String>()
        var servers: [MCPServer] = []

        for project in projects {
            let mcpsDir = project.appendingPathComponent("mcps")
            guard let entries = try? FileManager.default.contentsOfDirectory(
                at: mcpsDir, includingPropertiesForKeys: [.isDirectoryKey], options: [.skipsHiddenFiles]
            ) else { continue }

            for entry in entries {
                let metaURL = entry.appendingPathComponent("SERVER_METADATA.json")
                guard let data = try? Data(contentsOf: metaURL),
                      let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
                else { continue }

                let rawName = (json["serverIdentifier"] as? String) ?? entry.lastPathComponent
                guard seen.insert(rawName).inserted else { continue }
                let name = (json["serverName"] as? String) ?? rawName
                servers.append(MCPServer(
                    id: "cursor-\(rawName)",
                    name: name,
                    rawName: rawName,
                    tools: [],
                    isWildcard: true,
                    scope: .global,
                    source: .user,
                    type: "stdio",
                    command: nil,
                    args: [],
                    env: [:],
                    url: nil
                ))
            }
        }

        return servers.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    // MARK: - Plugins

    nonisolated static func loadPlugins() -> [ClaudePlugin] {
        var results: [ClaudePlugin] = []

        let pluginsLocal = cursorDir.appendingPathComponent("plugins/local")
        if let entries = try? FileManager.default.contentsOfDirectory(
            at: pluginsLocal, includingPropertiesForKeys: [.isDirectoryKey], options: [.skipsHiddenFiles]
        ) {
            for entry in entries {
                results.append(ClaudePlugin(
                    id: "local-\(entry.lastPathComponent)",
                    name: entry.lastPathComponent,
                    author: "local",
                    version: "—",
                    installedAt: "",
                    isEnabled: true
                ))
            }
        }

        let extensionsDir = cursorDir.appendingPathComponent("extensions")
        if let entries = try? FileManager.default.contentsOfDirectory(
            at: extensionsDir, includingPropertiesForKeys: [.isDirectoryKey], options: [.skipsHiddenFiles]
        ) {
            for entry in entries where entry.lastPathComponent != "extensions.json" {
                var isDir: ObjCBool = false
                guard FileManager.default.fileExists(atPath: entry.path, isDirectory: &isDir),
                      isDir.boolValue
                else { continue }
                let packageJSON = entry.appendingPathComponent("package.json")
                var name = entry.lastPathComponent
                var author = "cursor"
                var version = "—"
                if let data = try? Data(contentsOf: packageJSON),
                   let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
                    name = (json["displayName"] as? String)
                        ?? (json["name"] as? String)
                        ?? name
                    version = (json["version"] as? String) ?? version
                    if let pub = json["publisher"] as? String {
                        author = pub
                    } else if let authorObj = json["author"] as? [String: Any],
                              let authorName = authorObj["name"] as? String {
                        author = authorName
                    } else if let authorStr = json["author"] as? String {
                        author = authorStr
                    }
                }
                results.append(ClaudePlugin(
                    id: "ext-\(entry.lastPathComponent)",
                    name: name,
                    author: author,
                    version: version,
                    installedAt: "",
                    isEnabled: true
                ))
            }
        }

        return results.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    // MARK: - Models

    nonisolated static func selectedModelDisplayName() -> String? {
        guard let json = readCLIConfig() else { return nil }
        if let model = json["model"] as? [String: Any] {
            return (model["displayName"] as? String)
                ?? (model["displayNameShort"] as? String)
                ?? (model["displayModelId"] as? String)
        }
        return nil
    }

    nonisolated static func supportedModelNames() -> [String] {
        guard let json = readCLIConfig() else { return ["Auto"] }
        var names: [String] = []
        if let model = json["model"] as? [String: Any],
           let name = (model["displayName"] as? String) ?? (model["displayModelId"] as? String) {
            names.append(name)
        }
        if let history = json["modelSelectionHistory"] as? [String] {
            for item in history where !names.contains(item) {
                names.append(item)
            }
        }
        return names.isEmpty ? ["Auto"] : names
    }

    // MARK: - Sub-agents

    nonisolated static func loadCustomAgents() -> [SubAgent] {
        let dir = cursorDir.appendingPathComponent("agents")
        guard let files = try? FileManager.default.contentsOfDirectory(
            at: dir, includingPropertiesForKeys: nil, options: [.skipsHiddenFiles]
        ) else { return [] }

        return files
            .filter { $0.pathExtension == "md" }
            .compactMap { url -> SubAgent? in
                guard let content = try? String(contentsOf: url, encoding: .utf8) else { return nil }
                let parsed = FrontmatterParser.parse(content)
                let name = url.deletingPathExtension().lastPathComponent
                let toolsRaw = parsed.metadata["tools"] ?? ""
                let tools = toolsRaw
                    .split(separator: ",")
                    .map { $0.trimmingCharacters(in: .whitespaces) }
                    .filter { !$0.isEmpty }
                return SubAgent(
                    id: "cursor-\(name)",
                    name: parsed.metadata["name"] ?? name,
                    icon: "person.crop.circle.badge.plus",
                    description: parsed.metadata["description"] ?? "",
                    tools: tools.isEmpty ? SubAgent.knownTools : tools,
                    model: parsed.metadata["model"],
                    color: nil,
                    prompt: parsed.body.isEmpty ? nil : parsed.body,
                    filePath: url.path,
                    memory: nil,
                    scope: .global
                )
            }
    }

    // MARK: - Counts

    nonisolated static func sidebarCounts(supportedModelsCount: Int) -> [String: Int] {
        [
            "history": CursorHistoryLoader().entryCount(),
            "skills": loadSkills().count,
            "commands": loadCommands().count,
            "mcpServers": loadMCPServers().count,
            "models": supportedModelsCount,
            "plugins": loadPlugins().count,
            "subAgents": loadCustomAgents().count,
        ]
    }

    // MARK: - Private

    nonisolated private static func readCLIConfig() -> [String: Any]? {
        let url = cursorDir.appendingPathComponent("cli-config.json")
        guard let data = try? Data(contentsOf: url),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
        else { return nil }
        return json
    }
}
