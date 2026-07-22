import SwiftUI

struct HelpView: View {
    @State
    private var showShortcuts = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: SessionTheme.Spacing.xxl) {
                headerSection
                keyboardShortcutsSection
                featuresSection
                configSection
            }
            .padding(SessionTheme.Spacing.xxxl)
        }
        .frame(width: 540, height: 620)
        .background(SessionTheme.Colors.bgApp)
        .sheet(isPresented: $showShortcuts) {
            ShortcutHelpView()
        }
    }

    // MARK: - Header

    private var headerSection: some View {
        VStack(alignment: .leading, spacing: SessionTheme.Spacing.sm) {
            HStack(spacing: SessionTheme.Spacing.md) {
                Image(systemName: "questionmark.circle.fill")
                    .font(SessionTheme.Typography.title)
                    .foregroundStyle(SessionTheme.Colors.accent)
                    .symbolRenderingMode(.hierarchical)

                Text("Session Help")
                    .font(SessionTheme.Typography.heroTitle)
                    .foregroundStyle(SessionTheme.Colors.textPrimary)
            }

            Text("A native macOS companion for Claude Code")
                .font(SessionTheme.Typography.body)
                .foregroundStyle(SessionTheme.Colors.textSecondary)
        }
    }

    // MARK: - Keyboard Shortcuts

    private var keyboardShortcutsSection: some View {
        VStack(alignment: .leading, spacing: SessionTheme.Spacing.md) {
            HStack {
                sectionHeader("Keyboard Shortcuts", icon: "keyboard")
                Spacer()
                Button {
                    showShortcuts = true
                } label: {
                    Label("Show All", systemImage: "rectangle.on.rectangle")
                        .font(SessionTheme.Typography.caption)
                }
                .buttonStyle(.plain)
                .foregroundStyle(SessionTheme.Colors.accent)
            }

            VStack(spacing: SessionTheme.Spacing.xs) {
                shortcutRow("Universal Search", keys: "\u{2318}K")
                shortcutRow("Navigate Back", keys: "\u{2318}[")
                shortcutRow("Navigate Forward", keys: "\u{2318}]")
                shortcutRow("Toggle Tool Filter", keys: "\u{2318}T")
                Divider().opacity(0.2)
                shortcutRow("Move Up/Down", keys: "\u{2191} / \u{2193}")
                shortcutRow("Open / Activate", keys: "Return")
                Divider().opacity(0.2)
                shortcutRow("Increase Font Size", keys: "\u{2318}+")
                shortcutRow("Decrease Font Size", keys: "\u{2318}\u{2212}")
                shortcutRow("Reset Font Size", keys: "\u{2318}0")
                Divider().opacity(0.2)
                shortcutRow("Settings", keys: "\u{2318},")
                shortcutRow("Dismiss Overlay", keys: "ESC")
            }
            .padding(SessionTheme.Spacing.lg)
            .background(
                RoundedRectangle(cornerRadius: SessionTheme.Radius.md)
                    .fill(SessionTheme.Colors.bgCard)
                    .overlay(
                        RoundedRectangle(cornerRadius: SessionTheme.Radius.md)
                            .strokeBorder(SessionTheme.Colors.border.opacity(0.3))
                    )
            )
        }
    }

    // MARK: - Features

    private var featuresSection: some View {
        VStack(alignment: .leading, spacing: SessionTheme.Spacing.md) {
            sectionHeader("Features", icon: "star")

            VStack(alignment: .leading, spacing: SessionTheme.Spacing.sm) {
                featureRow("Session Browser", "Browse and search conversation history grouped by project")
                featureRow("Session Detail", "Rich timeline with markdown, code diffs, and tool output")
                featureRow("Universal Search", "Search across sessions, commands, skills, and more")
                featureRow("Configuration", "Manage commands, skills, MCP servers, models, and plugins")
                featureRow("Live Reload", "Auto-refreshes when session files change on disk")
                featureRow("Editor Integration", "Open files directly in VS Code, Cursor, Xcode, or Zed")
            }
            .padding(SessionTheme.Spacing.lg)
            .background(
                RoundedRectangle(cornerRadius: SessionTheme.Radius.md)
                    .fill(SessionTheme.Colors.bgCard)
                    .overlay(
                        RoundedRectangle(cornerRadius: SessionTheme.Radius.md)
                            .strokeBorder(SessionTheme.Colors.border.opacity(0.3))
                    )
            )
        }
    }

    // MARK: - Config

    private var configSection: some View {
        VStack(alignment: .leading, spacing: SessionTheme.Spacing.md) {
            sectionHeader("Getting Started", icon: "arrow.right.circle")

            VStack(alignment: .leading, spacing: SessionTheme.Spacing.sm) {
                Text(
                    // swiftlint:disable:next line_length
                    "Session reads session transcripts from **~/.claude/projects/**. Use Claude Code CLI normally — Session will automatically discover and display your sessions."
                )
                .font(SessionTheme.Typography.caption)
                .foregroundStyle(SessionTheme.Colors.textSecondary)
                .lineSpacing(SessionTheme.Spacing.xxs)

                Text(
                    // swiftlint:disable:next line_length
                    "Configure your preferred text editor and terminal in **Settings** (\u{2318},) to enable one-click file opening and command re-runs."
                )
                .font(SessionTheme.Typography.caption)
                .foregroundStyle(SessionTheme.Colors.textSecondary)
                .lineSpacing(SessionTheme.Spacing.xxs)
            }
            .padding(SessionTheme.Spacing.lg)
            .background(
                RoundedRectangle(cornerRadius: SessionTheme.Radius.md)
                    .fill(SessionTheme.Colors.bgCard)
                    .overlay(
                        RoundedRectangle(cornerRadius: SessionTheme.Radius.md)
                            .strokeBorder(SessionTheme.Colors.border.opacity(0.3))
                    )
            )
        }
    }

    // MARK: - Helpers

    private func sectionHeader(_ title: String, icon: String) -> some View {
        HStack(spacing: SessionTheme.Spacing.sm) {
            Image(systemName: icon)
                .font(SessionTheme.Typography.body)
                .foregroundStyle(SessionTheme.Colors.accent)
                .symbolRenderingMode(.hierarchical)

            Text(title)
                .font(SessionTheme.Typography.headingSmall)
                .foregroundStyle(SessionTheme.Colors.textPrimary)
        }
    }

    private func shortcutRow(_ label: String, keys: String) -> some View {
        HStack {
            Text(label)
                .font(SessionTheme.Typography.caption)
                .foregroundStyle(SessionTheme.Colors.textSecondary)

            Spacer()

            Text(keys)
                .font(SessionTheme.Typography.code)
                .foregroundStyle(SessionTheme.Colors.textPrimary)
                .padding(.horizontal, SessionTheme.Spacing.sm)
                .padding(.vertical, SessionTheme.Spacing.xxs)
                .background(
                    RoundedRectangle(cornerRadius: SessionTheme.Radius.xs)
                        .fill(SessionTheme.Colors.bgElevated)
                )
        }
    }

    private func featureRow(_ title: String, _ description: String) -> some View {
        HStack(alignment: .top, spacing: SessionTheme.Spacing.sm) {
            Image(systemName: "checkmark.circle.fill")
                .font(SessionTheme.Typography.micro)
                .foregroundStyle(SessionTheme.Colors.green)
                .padding(.top, SessionTheme.Spacing.xxs)

            VStack(alignment: .leading, spacing: SessionTheme.Spacing.xxs) {
                Text(title)
                    .font(SessionTheme.Typography.captionMedium)
                    .foregroundStyle(SessionTheme.Colors.textPrimary)

                Text(description)
                    .font(SessionTheme.Typography.tiny)
                    .foregroundStyle(SessionTheme.Colors.textTertiary)
            }
        }
    }
}
