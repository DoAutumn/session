import SwiftUI

struct MenuBarView: View {
    @Environment(AppState.self)
    private var appState
    @Environment(\.openWindow)
    private var openWindow
    @State
    private var menuBarState = MenuBarState()

    var body: some View {
        VStack(spacing: 0) {
            headerSection
            Divider().opacity(0.3)
            searchField
            Divider().opacity(0.3)
            sessionsList
            Divider().opacity(0.3)
            footerSection
        }
        .frame(width: 320)
        .background(SessionTheme.Colors.bgCard)
        .onAppear {
            reloadMenuBarContent()
        }
        .onChange(of: appState.providerKind) { _, _ in
            menuBarState.searchQuery = ""
            reloadMenuBarContent()
        }
        .onChange(of: appState.projects) { _, _ in
            reloadMenuBarContent()
        }
    }

    private func reloadMenuBarContent() {
        menuBarState.loadRecentSessions(from: appState.projects)
        menuBarState.loadStats(
            projects: appState.projects,
            providerKind: appState.providerKind
        )
    }

    // MARK: - Header

    private var headerSection: some View {
        VStack(alignment: .leading, spacing: SessionTheme.Spacing.sm) {
            HStack(spacing: SessionTheme.Spacing.sm) {
                if let nsImage = NSImage(named: "AppIcon") {
                    Image(nsImage: nsImage)
                        .resizable()
                        .frame(width: 24, height: 24)
                        .clipShape(RoundedRectangle(cornerRadius: 5))
                }

                Text("Session")
                    .font(SessionTheme.Typography.captionMedium)
                    .foregroundStyle(SessionTheme.Colors.textPrimary)

                Text("·")
                    .foregroundStyle(SessionTheme.Colors.textTertiary)

                Text(appState.providerKind.displayName)
                    .font(SessionTheme.Typography.caption)
                    .foregroundStyle(SessionTheme.Colors.textSecondary)

                Spacer()
            }

            if let stats = menuBarState.stats {
                HStack(spacing: SessionTheme.Spacing.md) {
                    statItem(
                        value: AnalyticsFormatters.formatLargeNumber(stats.totalSessions),
                        label: "sessions"
                    )
                    statItem(
                        value: AnalyticsFormatters.formatLargeNumber(stats.totalMessages),
                        label: "messages"
                    )
                    statItem(
                        value: AnalyticsFormatters.formatLargeNumber(stats.totalInputTokens + stats.totalOutputTokens),
                        label: "tokens"
                    )
                    if stats.totalCostUSD > 0 {
                        statItem(
                            value: AnalyticsFormatters.formatCost(stats.totalCostUSD),
                            label: "cost"
                        )
                    }
                }
            }
        }
        .padding(.horizontal, SessionTheme.Spacing.lg)
        .padding(.vertical, SessionTheme.Spacing.md)
    }

    private func statItem(value: String, label: String) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(value)
                .font(SessionTheme.Typography.captionMedium)
                .foregroundStyle(SessionTheme.Colors.textPrimary)
            Text(label)
                .font(SessionTheme.Typography.tiny)
                .foregroundStyle(SessionTheme.Colors.textTertiary)
        }
    }

    // MARK: - Search

    private var searchField: some View {
        HStack(spacing: SessionTheme.Spacing.sm) {
            Image(systemName: "magnifyingglass")
                .font(SessionTheme.Typography.small)
                .foregroundStyle(SessionTheme.Colors.textTertiary)

            TextField(
                "Search recent sessions...",
                text: Binding(
                    get: { menuBarState.searchQuery },
                    set: { menuBarState.searchQuery = $0 }
                )
            )
            .textFieldStyle(.plain)
            .font(SessionTheme.Typography.caption)
            .foregroundStyle(SessionTheme.Colors.textPrimary)

            if !menuBarState.searchQuery.isEmpty {
                Button {
                    menuBarState.searchQuery = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(SessionTheme.Typography.small)
                        .foregroundStyle(SessionTheme.Colors.textTertiary)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, SessionTheme.Spacing.lg)
        .padding(.vertical, SessionTheme.Spacing.sm)
    }

    // MARK: - Sessions List

    private var sessionsList: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: SessionTheme.Spacing.xxs) {
                let sessions = menuBarState.filteredSessions
                if sessions.isEmpty {
                    emptyState
                } else {
                    ForEach(sessions, id: \.session.id) { pair in
                        MenuBarSessionRow(
                            session: pair.session,
                            projectName: pair.project.name
                        ) {
                            openSessionInApp(pair.session, projectId: pair.project.id)
                        }
                    }
                }
            }
            .padding(SessionTheme.Spacing.sm)
        }
        .frame(maxHeight: 300)
    }

    private var emptyState: some View {
        VStack(spacing: SessionTheme.Spacing.sm) {
            Image(systemName: "text.bubble")
                .font(.system(size: 20))
                .foregroundStyle(SessionTheme.Colors.textTertiary)

            Text(menuBarState.searchQuery.isEmpty ? "No recent sessions" : "No matching sessions")
                .font(SessionTheme.Typography.caption)
                .foregroundStyle(SessionTheme.Colors.textTertiary)
        }
        .frame(maxWidth: .infinity)
        .padding(SessionTheme.Spacing.xl)
    }

    // MARK: - Footer

    private var footerSection: some View {
        Button {
            NSApp.activate()
            openWindow(id: "main")
        } label: {
            HStack(spacing: SessionTheme.Spacing.sm) {
                Text("Open Session")
                    .font(SessionTheme.Typography.captionMedium)

                Spacer()

                Image(systemName: "arrow.up.forward")
                    .font(SessionTheme.Typography.tiny)
                    .foregroundStyle(SessionTheme.Colors.textTertiary)
            }
            .padding(.horizontal, SessionTheme.Spacing.lg)
            .padding(.vertical, SessionTheme.Spacing.md)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .foregroundStyle(SessionTheme.Colors.textPrimary)
    }

    // MARK: - Actions

    private func openSessionInApp(_ session: Session, projectId: String) {
        NSApp.activate()
        appState.selectedProject = projectId
        appState.selectedSession = session
        appState.selectedNav = .sessions
    }
}

// MARK: - Session Row

private struct MenuBarSessionRow: View {
    let session: Session
    let projectName: String
    let action: () -> Void

    @State
    private var isHovered = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: SessionTheme.Spacing.sm) {
                Image(systemName: "text.bubble")
                    .font(SessionTheme.Typography.small)
                    .foregroundStyle(SessionTheme.Colors.textTertiary)
                    .frame(width: 18)

                VStack(alignment: .leading, spacing: SessionTheme.Spacing.xxs) {
                    Text(session.title)
                        .font(SessionTheme.Typography.captionMedium)
                        .foregroundStyle(SessionTheme.Colors.textPrimary)
                        .lineLimit(1)

                    Text(projectName)
                        .font(SessionTheme.Typography.tiny)
                        .foregroundStyle(SessionTheme.Colors.textTertiary)
                        .lineLimit(1)
                }

                Spacer()

                Text(session.timeAgo)
                    .font(SessionTheme.Typography.tiny)
                    .foregroundStyle(SessionTheme.Colors.textTertiary)
            }
            .padding(.horizontal, SessionTheme.Spacing.sm)
            .padding(.vertical, SessionTheme.Spacing.xs)
            .background(
                RoundedRectangle(cornerRadius: SessionTheme.Radius.sm)
                    .fill(isHovered ? SessionTheme.Colors.bgElevated : .clear)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
    }
}
