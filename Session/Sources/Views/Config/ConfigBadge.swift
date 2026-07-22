import SwiftUI

struct ConfigBadge: View {
    let text: String
    let fg: Color
    let bg: Color

    var body: some View {
        Text(text)
            .font(SessionTheme.Typography.tiny)
            .foregroundStyle(fg)
            .padding(.horizontal, SessionTheme.Spacing.sm)
            .padding(.vertical, 3)
            .background(Capsule().fill(bg))
    }
}

struct ConfigScopeBadge: View {
    let scope: ConfigScope

    var body: some View {
        HStack(spacing: SessionTheme.Spacing.xxs) {
            Image(systemName: iconName)
                .font(SessionTheme.Typography.pico)
            Text(label)
                .font(SessionTheme.Typography.pico)
        }
        .foregroundStyle(foreground)
        .padding(.horizontal, SessionTheme.Spacing.sm)
        .padding(.vertical, 2)
        .background(Capsule().fill(background))
    }

    private var iconName: String {
        switch scope {
        case .project: "folder.fill"
        case .global: "globe"
        case .plugin: "puzzlepiece.fill"
        }
    }

    private var label: String {
        switch scope {
        case .project: "Project"
        case .global: "Global"
        case .plugin: "Plugin"
        }
    }

    private var foreground: Color {
        switch scope {
        case .project: SessionTheme.Colors.green
        case .global: SessionTheme.Colors.textTertiary
        case .plugin: SessionTheme.Colors.blue
        }
    }

    private var background: Color {
        switch scope {
        case .project: SessionTheme.Colors.green.opacity(0.12)
        case .global: SessionTheme.Colors.textTertiary.opacity(0.08)
        case .plugin: SessionTheme.Colors.blue.opacity(0.12)
        }
    }
}

struct MCPServerSourceBadge: View {
    let server: MCPServer

    var body: some View {
        switch server.source {
        case .user:
            ConfigScopeBadge(scope: server.scope)
        case .cloudIntegration:
            badgeView(
                icon: "cloud.fill",
                text: "claude.ai",
                fg: SessionTheme.Colors.purple,
                bg: SessionTheme.Colors.purple.opacity(0.12)
            )
        case .plugin:
            badgeView(
                icon: "puzzlepiece.fill",
                text: "Built-in",
                fg: SessionTheme.Colors.blue,
                bg: SessionTheme.Colors.blue.opacity(0.12)
            )
        }
    }

    private func badgeView(icon: String, text: String, fg: Color, bg: Color) -> some View {
        HStack(spacing: SessionTheme.Spacing.xxs) {
            Image(systemName: icon)
                .font(SessionTheme.Typography.pico)
            Text(text)
                .font(SessionTheme.Typography.pico)
        }
        .foregroundStyle(fg)
        .padding(.horizontal, SessionTheme.Spacing.sm)
        .padding(.vertical, 2)
        .background(Capsule().fill(bg))
    }
}

enum ConfigHelpers {
    static func formatModel(_ model: String) -> String {
        model.replacingOccurrences(of: "claude-", with: "")
            .split(separator: "-")
            .prefix(2)
            .joined(separator: " ")
            .capitalized
    }
}
