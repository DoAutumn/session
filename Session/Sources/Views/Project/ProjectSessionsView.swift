import SwiftUI

struct ProjectSessionsView: View {
    let project: Project
    @Environment(AppState.self)
    private var appState
    @State
    private var isRevealed = false
    @State
    private var filterQuery = ""

    private var filteredSessions: [Session] {
        let q = filterQuery.trimmingCharacters(in: .whitespaces)
        guard !q.isEmpty else { return project.sessions }
        return project.sessions
            .compactMap { session -> (Session, Int)? in
                let best = max(
                    HighlightedText.fuzzyMatch(session.title, query: q)?.score ?? 0,
                    HighlightedText.fuzzyMatch(session.preview ?? "", query: q)?.score ?? 0,
                    HighlightedText.fuzzyMatch(session.id, query: q)?.score ?? 0
                )
                return best > 0 ? (session, best) : nil
            }
            .sorted { $0.1 > $1.1 }
            .map(\.0)
    }

    private static let screenID = "projectSessions"

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            header

            if filteredSessions.isEmpty, !filterQuery.isEmpty {
                ConfigEmptyState(
                    icon: "magnifyingglass",
                    message: "No sessions match \"\(filterQuery)\"",
                    hint: "Try a different search term"
                )
            } else {
                sessionsContent
            }
        }
        .background(SessionTheme.Colors.bgApp)
        .toolbar { projectToolbar }
        .task(id: project.id) {
            filterQuery = ""
            isRevealed = false
            try? await Task.sleep(for: .milliseconds(50))
            withAnimation(.easeOut(duration: 0.4)) {
                isRevealed = true
            }
        }
    }

    // MARK: - Header

    private var header: some View {
        VStack(alignment: .leading, spacing: SessionTheme.Spacing.sm) {
            HStack(spacing: SessionTheme.Spacing.md) {
                Image(systemName: "folder.fill")
                    .font(SessionTheme.Typography.headingSmall)
                    .foregroundStyle(SessionTheme.Colors.green)
                    .frame(width: 36, height: 36)
                    .background(
                        RoundedRectangle(cornerRadius: SessionTheme.Radius.md)
                            .fill(SessionTheme.Colors.green.opacity(0.15))
                    )

                VStack(alignment: .leading, spacing: SessionTheme.Spacing.xxs) {
                    Text(project.name)
                        .font(SessionTheme.Typography.heading)
                        .foregroundStyle(SessionTheme.Colors.textPrimary)

                    Text("\(project.sessions.count) \(project.sessions.count == 1 ? "session" : "sessions")")
                        .font(SessionTheme.Typography.tiny)
                        .foregroundStyle(SessionTheme.Colors.textTertiary)
                        .padding(.horizontal, SessionTheme.Spacing.sm)
                        .padding(.vertical, SessionTheme.Spacing.xxs)
                        .background(
                            Capsule().fill(SessionTheme.Colors.bgElevated)
                        )
                }

                Spacer()
            }

            Text(
                appState.providerKind == .cursor
                    ? "Cursor agent sessions for this project"
                    : "Claude Code sessions for this project"
            )
                .font(SessionTheme.Typography.caption)
                .foregroundStyle(SessionTheme.Colors.textSecondary)
                .lineSpacing(SessionTheme.Spacing.xxs)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, SessionTheme.Spacing.xxxl)
        .padding(.vertical, SessionTheme.Spacing.xl)
        .overlay(alignment: .bottom) {
            Divider().opacity(0.3)
        }
    }

    @ToolbarContentBuilder
    private var projectToolbar: some ToolbarContent {
        ToolbarItem(placement: .principal) {
            Spacer()
        }
        ToolbarItemGroup(placement: .primaryAction) {
            ConfigFilterField(searchQuery: $filterQuery, placeholder: "Find in Sessions\u{2026}")
                .frame(width: 200)

            Button {
                withAnimation(.easeInOut(duration: 0.25)) {
                    appState.sessionLayout = appState.sessionLayout == .grid ? .list : .grid
                }
            } label: {
                Image(systemName: appState.sessionLayout == .grid ? "list.bullet" : "square.grid.2x2")
                    .frame(width: 16, height: 16)
                    .contentTransition(.symbolEffect(.replace))
            }
            .help("Toggle layout")
        }
    }

    // MARK: - Sessions Content

    @ViewBuilder
    private var sessionsContent: some View {
        if appState.sessionLayout == .grid {
            sessionsGrid
        } else {
            sessionsList
        }
    }

    // MARK: - Grid (Masonry)

    private var sessionsGrid: some View {
        ScrollView {
            HStack(alignment: .top, spacing: SessionTheme.Spacing.lg) {
                ForEach(0 ..< 2, id: \.self) { column in
                    LazyVStack(spacing: SessionTheme.Spacing.lg) {
                        ForEach(sessionsForColumn(column), id: \.element.id) { index, session in
                            SessionCard(session: session, filterQuery: filterQuery)
                                .shimmerReveal(
                                    isRevealed: isRevealed,
                                    delay: Double(min(index, 7)) * 0.04,
                                    cornerRadius: SessionTheme.Radius.md
                                )
                        }
                    }
                }
            }
            .padding(.horizontal, SessionTheme.Spacing.xxl)
            .padding(.top, SessionTheme.Spacing.lg)
            .padding(.bottom, SessionTheme.Spacing.xxl)
        }
    }

    private func sessionsForColumn(_ column: Int) -> [(offset: Int, element: Session)] {
        Array(filteredSessions.enumerated()).filter { $0.offset % 2 == column }
    }

    // MARK: - List

    private var sessionsList: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: SessionTheme.Spacing.md) {
                ForEach(Array(filteredSessions.enumerated()), id: \.element.id) { index, session in
                    SessionListRow(session: session, filterQuery: filterQuery)
                        .shimmerReveal(
                            isRevealed: isRevealed,
                            delay: Double(min(index, 9)) * 0.03,
                            cornerRadius: SessionTheme.Radius.md
                        )
                }
            }
            .padding(.horizontal, SessionTheme.Spacing.xxl)
            .padding(.top, SessionTheme.Spacing.lg)
            .padding(.bottom, SessionTheme.Spacing.xxl)
        }
    }
}

// MARK: - Session Card (Grid)

private struct SessionCard: View {
    let session: Session
    var filterQuery: String = ""
    @Environment(AppState.self)
    private var appState
    @Environment(\.provider)
    private var provider
    @State
    private var isHovered = false
    @State
    private var showDeleteConfirm = false

    private var isSelected: Bool {
        appState.selectedSession == session
    }

    var body: some View {
        ZStack(alignment: .topTrailing) {
            Button {
                guard appState.selectedSession?.id != session.id else { return }
                appState.selectedSession = session
            } label: {
                VStack(alignment: .leading, spacing: SessionTheme.Spacing.sm) {
                    Text(HighlightedText.fuzzyAttributedString(session.title, query: filterQuery))
                        .font(SessionTheme.Typography.bodyMedium)
                        .foregroundStyle(SessionTheme.Colors.textPrimary)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)

                    if let preview = session.preview {
                        Text(HighlightedText.fuzzyAttributedString(preview, query: filterQuery))
                            .font(SessionTheme.Typography.caption)
                            .foregroundStyle(SessionTheme.Colors.textSecondary)
                            .lineLimit(4)
                            .multilineTextAlignment(.leading)
                    }

                    SessionBadgeRow(session: session)
                        .padding(.top, SessionTheme.Spacing.xs)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(18)
                .cardChrome(isHovered: isHovered, isSelected: isSelected)
                .overlay(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 2)
                        .fill(isSelected ? SessionTheme.Colors.accent : SessionTheme.Colors.accent.opacity(0.3))
                        .frame(width: 3)
                        .padding(.vertical, SessionTheme.Spacing.sm)
                }
            }
            .buttonStyle(.plain)

            if isHovered {
                sessionActions
            }
        }
        .onHover { isHovered = $0 }
        .alert("Delete Session?", isPresented: $showDeleteConfirm) {
            Button("Delete", role: .destructive) { appState.deleteSession(session) }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This will permanently remove the session file.")
        }
    }

    private var sessionActions: some View {
        HStack(spacing: 4) {
            Button {
                NSPasteboard.general.clearContents()
                NSPasteboard.general.setString(provider.resumeCommand(for: session.id), forType: .string)
                appState.showToast("Copied to clipboard", icon: "doc.on.doc")
            } label: {
                Image(systemName: "doc.on.doc")
                    .font(.system(size: 11))
                    .foregroundStyle(SessionTheme.Colors.textSecondary)
                    .frame(width: 22, height: 22)
                    .background(Circle().fill(SessionTheme.Colors.bgCard))
                    .overlay(Circle().stroke(SessionTheme.Colors.border.opacity(0.5), lineWidth: 0.5))
            }
            .buttonStyle(.plain)
            .help("Copy: \(provider.resumeCommand(for: session.id))")

            Button {
                showDeleteConfirm = true
            } label: {
                Image(systemName: "trash")
                    .font(.system(size: 11))
                    .foregroundStyle(SessionTheme.Colors.red)
                    .frame(width: 22, height: 22)
                    .background(Circle().fill(SessionTheme.Colors.bgCard))
                    .overlay(Circle().stroke(SessionTheme.Colors.border.opacity(0.5), lineWidth: 0.5))
            }
            .buttonStyle(.plain)
            .help("Delete session")
        }
        .padding(6)
    }
}

// MARK: - Session List Row

private struct SessionListRow: View {
    let session: Session
    var filterQuery: String = ""
    @Environment(AppState.self)
    private var appState
    @Environment(\.provider)
    private var provider
    @State
    private var isHovered = false
    @State
    private var showDeleteConfirm = false

    private var isSelected: Bool {
        appState.selectedSession == session
    }

    var body: some View {
        ZStack(alignment: .trailing) {
            Button {
                guard appState.selectedSession?.id != session.id else { return }
                appState.selectedSession = session
            } label: {
                VStack(alignment: .leading, spacing: SessionTheme.Spacing.sm) {
                    Text(HighlightedText.fuzzyAttributedString(session.title, query: filterQuery))
                        .font(SessionTheme.Typography.bodyMedium)
                        .foregroundStyle(SessionTheme.Colors.textPrimary)
                        .lineLimit(1)

                    if let preview = session.preview {
                        Text(HighlightedText.fuzzyAttributedString(preview, query: filterQuery))
                            .font(SessionTheme.Typography.caption)
                            .foregroundStyle(SessionTheme.Colors.textSecondary)
                            .lineLimit(2)
                    }

                    SessionBadgeRow(session: session)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(SessionTheme.Spacing.lg)
                .cardChrome(isHovered: isHovered, isSelected: isSelected)
                .overlay(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 2)
                        .fill(isSelected ? SessionTheme.Colors.accent : SessionTheme.Colors.accent.opacity(0.3))
                        .frame(width: 3)
                        .padding(.vertical, SessionTheme.Spacing.sm)
                }
            }
            .buttonStyle(.plain)

            if isHovered {
                sessionActions
            }
        }
        .onHover { isHovered = $0 }
        .alert("Delete Session?", isPresented: $showDeleteConfirm) {
            Button("Delete", role: .destructive) { appState.deleteSession(session) }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This will permanently remove the session file.")
        }
    }

    private var sessionActions: some View {
        HStack(spacing: 4) {
            Button {
                NSPasteboard.general.clearContents()
                NSPasteboard.general.setString(provider.resumeCommand(for: session.id), forType: .string)
                appState.showToast("Copied to clipboard", icon: "doc.on.doc")
            } label: {
                Image(systemName: "doc.on.doc")
                    .font(.system(size: 11))
                    .foregroundStyle(SessionTheme.Colors.textSecondary)
                    .frame(width: 22, height: 22)
                    .background(Circle().fill(SessionTheme.Colors.bgCard))
                    .overlay(Circle().stroke(SessionTheme.Colors.border.opacity(0.5), lineWidth: 0.5))
            }
            .buttonStyle(.plain)
            .help("Copy: \(provider.resumeCommand(for: session.id))")

            Button {
                showDeleteConfirm = true
            } label: {
                Image(systemName: "trash")
                    .font(.system(size: 11))
                    .foregroundStyle(SessionTheme.Colors.red)
                    .frame(width: 22, height: 22)
                    .background(Circle().fill(SessionTheme.Colors.bgCard))
                    .overlay(Circle().stroke(SessionTheme.Colors.border.opacity(0.5), lineWidth: 0.5))
            }
            .buttonStyle(.plain)
            .help("Delete session")
        }
        .padding(.trailing, SessionTheme.Spacing.sm)
    }
}

// MARK: - Shared Badge Row

private struct SessionBadgeRow: View {
    let session: Session

    var body: some View {
        HStack(spacing: SessionTheme.Spacing.sm) {
            if session.isSidechain {
                Label(
                    session.agentId ?? "Agent",
                    systemImage: "cpu"
                )
                .font(SessionTheme.Typography.tiny)
                .foregroundStyle(SessionTheme.Colors.purple)
                .padding(.horizontal, SessionTheme.Spacing.sm)
                .padding(.vertical, 3)
                .background(
                    Capsule().fill(SessionTheme.Colors.purple.opacity(0.15))
                )
            }

            if let model = session.model {
                badge(formatModel(model), fg: SessionTheme.Colors.accent, bg: SessionTheme.Colors.accentDim)
            }

            if session.totalTokens > 0 {
                badge(
                    "\(formatTokens(session.totalTokens)) tk",
                    fg: SessionTheme.Colors.blue,
                    bg: SessionTheme.Colors.blue.opacity(0.15)
                )
            }

            badge(
                "\(session.turnCount) \(session.turnCount == 1 ? "turn" : "turns")",
                fg: SessionTheme.Colors.textTertiary,
                bg: SessionTheme.Colors.bgElevated
            )

            Spacer(minLength: 0)

            Text(session.timeAgo)
                .font(SessionTheme.Typography.tiny)
                .foregroundStyle(SessionTheme.Colors.textTertiary)
                .lineLimit(1)
        }
    }

    private func badge(_ text: String, fg: Color, bg: Color) -> some View {
        Text(text)
            .font(SessionTheme.Typography.tiny)
            .foregroundStyle(fg)
            .padding(.horizontal, SessionTheme.Spacing.sm)
            .padding(.vertical, 3)
            .background(
                Capsule().fill(bg)
            )
    }

    private func formatTokens(_ count: Int) -> String {
        if count >= 1000 {
            let k = Double(count) / 1000.0
            return k.truncatingRemainder(dividingBy: 1) == 0
                ? "\(Int(k))k"
                : String(format: "%.1fk", k)
        }
        return "\(count)"
    }

    private func formatModel(_ model: String) -> String {
        let name = model.replacingOccurrences(of: "claude-", with: "")

        if name.hasPrefix("opus-") {
            let version = name.dropFirst("opus-".count).prefix(while: { $0 != "-" && $0 != "_" })
            return "Opus \(version.replacingOccurrences(of: "-", with: "."))"
        } else if name.hasPrefix("sonnet-") {
            let version = name.dropFirst("sonnet-".count).prefix(while: { $0 != "-" && $0 != "_" })
            return "Sonnet \(version.replacingOccurrences(of: "-", with: "."))"
        } else if name.hasPrefix("haiku-") {
            let version = name.dropFirst("haiku-".count).prefix(while: { $0 != "-" && $0 != "_" })
            return "Haiku \(version.replacingOccurrences(of: "-", with: "."))"
        }

        return model
    }
}
