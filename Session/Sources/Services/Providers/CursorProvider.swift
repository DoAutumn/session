import SwiftUI

struct CursorProvider: ProviderDescribing {
    let name = String(localized: "Cursor")
    let assistantName = String(localized: "Cursor")
    let assistantAvatarLetter = "C"
    let statusActiveText = String(localized: "Cursor active")
    let companionTagline = String(localized: "Your Cursor companion")
    let capabilities: Set<ProviderCapability> = [
        .skills,
        .commands,
        .mcpServers,
        .models,
        .plugins,
        .subAgents,
    ]
    let projectsPath = "~/.cursor/projects"
    let cliPath = "/usr/local/bin/cursor"
    let cliLabel = String(localized: "Cursor Path")
    let defaultModelName: String = {
        CursorConfigLoader.selectedModelDisplayName() ?? "Auto"
    }()
    let supportedModels: [String] = CursorConfigLoader.supportedModelNames()

    let toolDefinitions: [String: ToolDefinition] = [
        "Read": ToolDefinition(displayName: String(localized: "Read"), icon: "doc.text"),
        "Write": ToolDefinition(displayName: String(localized: "Write"), icon: "doc.text.fill"),
        "StrReplace": ToolDefinition(displayName: String(localized: "Edit"), icon: "pencil"),
        "Shell": ToolDefinition(displayName: String(localized: "Shell"), icon: "terminal"),
        "Glob": ToolDefinition(displayName: String(localized: "Glob"), icon: "magnifyingglass"),
        "Grep": ToolDefinition(displayName: String(localized: "Grep"), icon: "text.magnifyingglass"),
        "Task": ToolDefinition(displayName: String(localized: "Task"), icon: "checklist"),
        "Delete": ToolDefinition(displayName: String(localized: "Delete"), icon: "trash"),
        "EditNotebook": ToolDefinition(displayName: String(localized: "Notebook"), icon: "book"),
        "GenerateImage": ToolDefinition(displayName: String(localized: "Image"), icon: "photo"),
        "WebSearch": ToolDefinition(displayName: String(localized: "Web Search"), icon: "globe"),
        "WebFetch": ToolDefinition(displayName: String(localized: "Web Fetch"), icon: "link"),
        "CallMcpTool": ToolDefinition(displayName: String(localized: "MCP"), icon: "powerplug"),
        "AwaitShell": ToolDefinition(displayName: String(localized: "Await"), icon: "hourglass"),
    ]

    func resumeCommand(for sessionId: String) -> String {
        "agent --resume \(sessionId)"
    }

    let configurationItems: [ConfigurationItem] = [
        ConfigurationItem(
            id: "skills",
            icon: "bolt.fill",
            iconColor: SessionTheme.Colors.accent,
            title: String(localized: "Skills"),
            count: String(localized: "Agent skills"),
            description: String(localized: "Skills from ~/.cursor/skills-cursor and ~/.claude/skills"),
            requiredCapability: .skills
        ),
        ConfigurationItem(
            id: "commands",
            icon: "slash.circle",
            iconColor: SessionTheme.Colors.blue,
            title: String(localized: "Slash Commands"),
            count: String(localized: "Available"),
            description: String(localized: "Slash commands from ~/.claude/commands"),
            requiredCapability: .commands
        ),
        ConfigurationItem(
            id: "mcpServers",
            icon: "powerplug.fill",
            iconColor: SessionTheme.Colors.green,
            title: String(localized: "MCP Servers"),
            count: String(localized: "Project MCPs"),
            description: String(localized: "MCP servers discovered under ~/.cursor/projects"),
            requiredCapability: .mcpServers
        ),
        ConfigurationItem(
            id: "models",
            icon: "brain.fill",
            iconColor: SessionTheme.Colors.purple,
            title: String(localized: "Models"),
            count: "Auto",
            description: String(localized: "Model preferences from ~/.cursor/cli-config.json"),
            requiredCapability: .models
        ),
        ConfigurationItem(
            id: "plugins",
            icon: "puzzlepiece.fill",
            iconColor: SessionTheme.Colors.teal,
            title: String(localized: "Plugins"),
            count: String(localized: "Extensions"),
            description: String(localized: "Cursor plugins and extensions"),
            requiredCapability: .plugins
        ),
        ConfigurationItem(
            id: "subAgents",
            icon: "person.2.fill",
            iconColor: SessionTheme.Colors.orange,
            title: String(localized: "Sub-agents"),
            count: String(localized: "Custom"),
            description: String(localized: "Custom agents from ~/.cursor/agents"),
            requiredCapability: .subAgents
        ),
    ]

    /// Analytics + History stay available; TODOs and Claude-only config are hidden.
    var navigationItems: [NavigationItem] {
        [
            .sessions,
            .analytics,
            .history,
            .skills,
            .commands,
            .mcpServers,
            .plugins,
            .models,
            .subAgents,
        ]
    }
}
