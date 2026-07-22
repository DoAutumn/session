import SwiftUI

struct HistoryListView: View {
    @Environment(AppState.self)
    private var appState

    @Environment(\.accessibilityReduceMotion)
    private var reduceMotion

    @Environment(\.historyLoader)
    private var historyLoader

    @State
    private var sessions: [HistorySession] = []

    @State
    private var isLoaded = false

    @State
    private var isRevealed = false

    @State
    private var filterQuery = ""

    @State
    private var selectedProject: String?

    @State
    private var fileWatcher: FileWatcher?

    @State
    private var clearOlderThanDays: Int?

    private static let screenID = NavigationItem.history.id
    private static let pageSize = 30

    @State
    private var visibleCount: Int = HistoryListView.pageSize

    // MARK: - Computed

    private var allProjects: [String] {
        var seen = Set<String>()
        var projects: [String] = []
        for session in sessions where seen.insert(session.project).inserted {
            projects.append(session.project)
        }
        return projects
    }

    private var filteredSessions: [HistorySession] {
        var result = sessions

        if let project = selectedProject {
            result = result.filter { $0.project == project }
        }

        let q = filterQuery.trimmingCharacters(in: .whitespaces)
        if !q.isEmpty {
            result = result
                .compactMap { session -> (HistorySession, Int)? in
                    let snippetScore = HighlightedText.fuzzyMatch(session.snippet, query: q)?.score ?? 0
                    let projectScore = HighlightedText.fuzzyMatch(session.projectName, query: q)?.score ?? 0
                    let allPromptsScore = session.entries
                        .map { HighlightedText.fuzzyMatch($0.display, query: q)?.score ?? 0 }
                        .max() ?? 0
                    let best = max(snippetScore, projectScore, allPromptsScore)
                    return best > 0 ? (session, best) : nil
                }
                .sorted { $0.1 > $1.1 }
                .map(\.0)
        }

        return result
    }

    private var groupedSessions: [(group: HistoryDateGroup, sessions: [HistorySession])] {
        let visible = Array(filteredSessions.prefix(visibleCount))
        let grouped = Dictionary(grouping: visible) { $0.dateGroup }
        return HistoryDateGroup.allCases.compactMap { group in
            guard let items = grouped[group], !items.isEmpty else { return nil }
            return (group: group, sessions: items)
        }
    }

    private var countText: String {
        let total = sessions.count
        let filtered = filteredSessions.count
        if selectedProject != nil || !filterQuery.isEmpty {
            return "\(filtered) of \(total) \(total == 1 ? "session" : "sessions")"
        }
        return "\(total) \(total == 1 ? "session" : "sessions")"
    }

    // MARK: - Body

    var body: some View {
        listContent
    }

    // MARK: - List Content

    private var listContent: some View {
        VStack(spacing: 0) {
            header

            if !isLoaded {
                ConfigSkeletonView(layout: appState.configLayout(for: Self.screenID))
            } else if sessions.isEmpty {
                ConfigEmptyState(
                    icon: "clock.arrow.circlepath",
                    message: "No history found",
                    hint: appState.providerKind == .cursor
                        ? "~/.cursor/chats/**/prompt_history.json"
                        : "~/.claude/history.jsonl"
                )
            } else if filteredSessions.isEmpty {
                ConfigEmptyState(
                    icon: "magnifyingglass",
                    message: "No sessions match your search",
                    hint: "Try a different search term or project"
                )
            } else {
                historyContent
            }
        }
        .background(SessionTheme.Colors.bgApp)
        .toolbar {
            HistoryToolbarContent(
                screenID: Self.screenID,
                filterQuery: $filterQuery,
                selectedProject: $selectedProject,
                allProjects: allProjects,
                clearOlderThanDays: $clearOlderThanDays,
                hasEntries: !sessions.isEmpty
            )
        }
        .task {
            await loadHistory()
        }
        .onAppear {
            guard fileWatcher == nil else { return }
            let historyPath: String
            switch appState.providerKind {
            case .cursor:
                historyPath = FileManager.default.homeDirectoryForCurrentUser
                    .appendingPathComponent(".cursor/chats").path
            case .claudeCode:
                historyPath = FileManager.default.homeDirectoryForCurrentUser
                    .appendingPathComponent(".claude/history.jsonl").path
            }
            let watcher = FileWatcher {
                Task { await loadHistory() }
            }
            watcher.start(path: historyPath)
            fileWatcher = watcher
        }
        .onChange(of: appState.providerKind) { _, _ in
            fileWatcher?.stop()
            fileWatcher = nil
            Task { await loadHistory() }
        }
        .onDisappear {
            fileWatcher?.stop()
            fileWatcher = nil
        }
        .confirmationDialog(
            clearConfirmationTitle,
            isPresented: Binding(
                get: { clearOlderThanDays != nil },
                set: { if !$0 { clearOlderThanDays = nil } }
            ),
            titleVisibility: .visible
        ) {
            Button("Delete", role: .destructive) {
                if let days = clearOlderThanDays {
                    clearHistory(olderThanDays: days)
                }
                clearOlderThanDays = nil
            }
        }
    }

    // MARK: - Header

    private var header: some View {
        VStack(alignment: .leading, spacing: SessionTheme.Spacing.sm) {
            HStack(spacing: SessionTheme.Spacing.md) {
                Image(systemName: NavigationItem.history.systemImage)
                    .font(SessionTheme.Typography.headingSmall)
                    .foregroundStyle(SessionTheme.Colors.accent)
                    .frame(width: 36, height: 36)
                    .background(
                        RoundedRectangle(cornerRadius: SessionTheme.Radius.md)
                            .fill(SessionTheme.Colors.accent.opacity(0.15))
                    )

                VStack(alignment: .leading, spacing: SessionTheme.Spacing.xxs) {
                    Text("History")
                        .font(SessionTheme.Typography.heading)
                        .foregroundStyle(SessionTheme.Colors.textPrimary)

                    Text(countText)
                        .font(SessionTheme.Typography.tiny)
                        .foregroundStyle(SessionTheme.Colors.textTertiary)
                        .padding(.horizontal, SessionTheme.Spacing.sm)
                        .padding(.vertical, SessionTheme.Spacing.xxs)
                        .background(Capsule().fill(SessionTheme.Colors.bgElevated))
                }

                Spacer()
            }

            Text(
                appState.providerKind == .cursor
                    ? "Your Cursor prompt history across all projects"
                    : "Your Claude Code session history across all projects"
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

    // MARK: - Content

    @ViewBuilder
    private var historyContent: some View {
        if appState.configLayout(for: Self.screenID) == .grid {
            historyGrid
        } else {
            historyList
        }
    }

    private var historyGrid: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: SessionTheme.Spacing.lg) {
                ForEach(groupedSessions, id: \.group) { group, groupSessions in
                    dateGroupHeader(group)

                    let enumerated = Array(groupSessions.enumerated())
                    let columns = balancedColumns(from: enumerated)

                    HStack(alignment: .top, spacing: SessionTheme.Spacing.lg) {
                        ForEach(0 ..< 2, id: \.self) { column in
                            LazyVStack(spacing: SessionTheme.Spacing.md) {
                                ForEach(columns[column], id: \.element.id) { index, session in
                                    HistorySessionCard(
                                        session: session,
                                        filterQuery: filterQuery,
                                        onDelete: { deleteSession(session) }
                                    )
                                    .shimmerReveal(
                                        isRevealed: isRevealed,
                                        delay: Double(min(index, 7)) * 0.04,
                                        cornerRadius: SessionTheme.Radius.md
                                    )
                                    .onAppear { loadMoreIfNeeded(session: session) }
                                }
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, SessionTheme.Spacing.xxxl)
            .padding(.top, SessionTheme.Spacing.lg)
            .padding(.bottom, SessionTheme.Spacing.xxl)
        }
        .scrollIndicators(.never)
    }

    private var historyList: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: SessionTheme.Spacing.sm) {
                ForEach(groupedSessions, id: \.group) { group, groupSessions in
                    dateGroupHeader(group)

                    ForEach(Array(groupSessions.enumerated()), id: \.element.id) { index, session in
                        HistorySessionCard(
                            session: session,
                            filterQuery: filterQuery,
                            onDelete: { deleteSession(session) }
                        )
                        .shimmerReveal(
                            isRevealed: isRevealed,
                            delay: Double(min(index, 9)) * 0.03,
                            cornerRadius: SessionTheme.Radius.md
                        )
                        .onAppear { loadMoreIfNeeded(session: session) }
                    }
                }
            }
            .padding(.horizontal, SessionTheme.Spacing.xxxl)
            .padding(.top, SessionTheme.Spacing.lg)
            .padding(.bottom, SessionTheme.Spacing.xxl)
        }
        .scrollIndicators(.never)
    }

    private func dateGroupHeader(_ group: HistoryDateGroup) -> some View {
        HStack(spacing: SessionTheme.Spacing.sm) {
            Text(group.title.uppercased())
                .font(SessionTheme.Typography.sectionHeader)
                .foregroundStyle(SessionTheme.Colors.textTertiary)
                .tracking(0.5)

            Rectangle()
                .fill(SessionTheme.Colors.border)
                .frame(height: 1)
        }
        .padding(.top, SessionTheme.Spacing.md)
        .padding(.bottom, SessionTheme.Spacing.xs)
    }

    // MARK: - Helpers

    private func balancedColumns(
        from items: [(offset: Int, element: HistorySession)]
    ) -> [[(offset: Int, element: HistorySession)]] {
        var columns: [[(offset: Int, element: HistorySession)]] = [[], []]
        var heights: [Int] = [0, 0]
        for item in items {
            let weight = max(2, min(item.element.promptCount + 1, 6))
            let shorter = heights[0] <= heights[1] ? 0 : 1
            columns[shorter].append(item)
            heights[shorter] += weight
        }
        return columns
    }

    private func deleteSession(_ session: HistorySession) {
        let sorted = session.entries.sorted { e1, e2 in
            let i1 = Int(e1.id.split(separator: "-").last ?? "") ?? 0
            let i2 = Int(e2.id.split(separator: "-").last ?? "") ?? 0
            return i1 > i2
        }
        for entry in sorted {
            historyLoader.delete(entry: entry)
        }
        withAnimation(.easeInOut(duration: 0.25)) {
            sessions.removeAll { $0.id == session.id }
        }
        syncSidebarCount()
        appState.showToast("Session deleted", icon: "trash")
    }

    private func loadMoreIfNeeded(session: HistorySession) {
        let all = filteredSessions
        guard let index = all.firstIndex(of: session) else { return }
        guard index >= visibleCount - 5, visibleCount < all.count else { return }
        visibleCount += Self.pageSize
    }

    private func loadHistory() async {
        let loader = historyLoader
        let result = await Task.detached {
            loader.loadSessions()
        }.value

        sessions = result
        syncSidebarCount()

        if !isLoaded {
            try? await Task.sleep(for: .milliseconds(400))
            withAnimation(.easeOut(duration: 0.35)) {
                isLoaded = true
            }
        }

        isRevealed = false
        try? await Task.sleep(for: .milliseconds(50))
        withAnimation(.easeOut(duration: 0.4)) {
            isRevealed = true
        }
    }

    private var clearConfirmationTitle: String {
        guard let days = clearOlderThanDays else { return "Delete old sessions?" }
        return "Delete sessions older than \(Self.clearOptionLabel(for: days))?"
    }

    private static func clearOptionLabel(for days: Int) -> String {
        switch days {
        case 14: "2 weeks"
        case 30: "1 month"
        case 90: "3 months"
        case 180: "6 months"
        default: "\(days) days"
        }
    }

    private func clearHistory(olderThanDays days: Int) {
        let removed = historyLoader.deleteOlderThan(days: days)
        guard removed > 0 else {
            appState.showToast("No sessions older than \(Self.clearOptionLabel(for: days))")
            return
        }
        let cutoff = Date().addingTimeInterval(-Double(days) * 86400)
        withAnimation(.easeInOut(duration: 0.25)) {
            sessions.removeAll { $0.startedAt < cutoff }
        }
        syncSidebarCount()
        let label = Self.clearOptionLabel(for: days)
        appState.showToast(
            "Deleted \(removed) \(removed == 1 ? "prompt" : "prompts") older than \(label)",
            icon: "trash"
        )
    }

    private func syncSidebarCount() {
        appState.sidebarCounts[NavigationItem.history.id] = sessions.count
    }
}

// MARK: - Session Card

private struct HistorySessionCard: View {
    let session: HistorySession
    var filterQuery: String = ""
    let onDelete: () -> Void

    @State private var isHovered = false
    @State private var isExpanded = false
    @State private var idCopied = false
    @State private var showDeleteConfirmation = false

    var body: some View {
        VStack(alignment: .leading, spacing: SessionTheme.Spacing.sm) {
            // Header row
            HStack(alignment: .center, spacing: SessionTheme.Spacing.sm) {
                Label {
                    Text(HighlightedText.fuzzyAttributedString(session.projectName, query: filterQuery))
                } icon: {
                    Image(systemName: "shippingbox")
                }
                .font(SessionTheme.Typography.code)
                .foregroundStyle(SessionTheme.Colors.textTertiary)
                .lineLimit(1)
                .padding(.horizontal, SessionTheme.Spacing.sm)
                .padding(.vertical, 3)
                .background(
                    RoundedRectangle(cornerRadius: SessionTheme.Radius.sm)
                        .fill(SessionTheme.Colors.bgElevated)
                )

                if session.promptCount > 1 {
                    Text("\(session.promptCount) prompts")
                        .font(SessionTheme.Typography.tiny)
                        .foregroundStyle(SessionTheme.Colors.textTertiary)
                        .padding(.horizontal, SessionTheme.Spacing.sm)
                        .padding(.vertical, 3)
                        .background(
                            Capsule().fill(SessionTheme.Colors.bgElevated)
                        )
                }

                Spacer()

                Text(session.timeAgo)
                    .font(SessionTheme.Typography.tiny)
                    .foregroundStyle(SessionTheme.Colors.textTertiary)

                // Copy session ID
                Button {
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(session.id, forType: .string)
                    idCopied = true
                    DispatchQueue.main.asyncAfter(deadline: .now() + 2) { idCopied = false }
                } label: {
                    Image(systemName: idCopied ? "checkmark" : "number.square")
                        .font(SessionTheme.Typography.tiny)
                        .foregroundStyle(idCopied ? SessionTheme.Colors.green : SessionTheme.Colors.textTertiary)
                        .contentTransition(.symbolEffect(.replace))
                }
                .buttonStyle(.plain)
                .help("Copy Session ID")

                // Delete
                Button {
                    showDeleteConfirmation = true
                } label: {
                    Image(systemName: "trash")
                        .font(SessionTheme.Typography.tiny)
                        .foregroundStyle(SessionTheme.Colors.textTertiary)
                }
                .buttonStyle(.plain)
                .help("Delete Session")
            }

            // First prompt snippet
            Text(HighlightedText.fuzzyAttributedString(session.snippet, query: filterQuery))
                .font(SessionTheme.Typography.bodyMedium)
                .foregroundStyle(SessionTheme.Colors.textPrimary)
                .lineLimit(3)
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)

            // Expand/collapse for additional prompts
            if session.promptCount > 1 {
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        isExpanded.toggle()
                    }
                } label: {
                    HStack(spacing: SessionTheme.Spacing.xs) {
                        Image(systemName: "chevron.right")
                            .font(SessionTheme.Typography.tiny)
                            .rotationEffect(.degrees(isExpanded ? 90 : 0))
                        Text(isExpanded ? "Hide prompts" : "Preview all \(session.promptCount) prompts")
                            .font(SessionTheme.Typography.tiny)
                    }
                    .foregroundStyle(SessionTheme.Colors.accent)
                }
                .buttonStyle(.plain)

                if isExpanded {
                    promptPreview
                        .transition(.opacity.combined(with: .move(edge: .top)))
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(SessionTheme.Spacing.lg)
        .cardChrome(isHovered: isHovered)
        .onHover { isHovered = $0 }
        .confirmationDialog(
            "Delete this session?",
            isPresented: $showDeleteConfirmation,
            titleVisibility: .visible
        ) {
            Button("Delete", role: .destructive) { onDelete() }
        }
    }

    private var promptPreview: some View {
        VStack(alignment: .leading, spacing: SessionTheme.Spacing.xs) {
            ForEach(Array(session.entries.enumerated()), id: \.element.id) { index, entry in
                HStack(alignment: .top, spacing: SessionTheme.Spacing.sm) {
                    Text("\(index + 1)")
                        .font(SessionTheme.Typography.tiny)
                        .foregroundStyle(SessionTheme.Colors.textTertiary)
                        .frame(width: 16, alignment: .trailing)
                        .padding(.top, 2)

                    Text(HighlightedText.fuzzyAttributedString(entry.snippet, query: filterQuery))
                        .font(SessionTheme.Typography.caption)
                        .foregroundStyle(SessionTheme.Colors.textSecondary)
                        .lineLimit(2)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }

                if index < session.entries.count - 1 {
                    Divider().opacity(0.2)
                }
            }
        }
        .padding(SessionTheme.Spacing.md)
        .background(
            RoundedRectangle(cornerRadius: SessionTheme.Radius.sm)
                .fill(SessionTheme.Colors.bgElevated)
        )
    }
}

// MARK: - History Toolbar

private struct HistoryToolbarContent: ToolbarContent {
    let screenID: String
    @Binding var filterQuery: String
    @Binding var selectedProject: String?
    let allProjects: [String]
    @Binding var clearOlderThanDays: Int?
    let hasEntries: Bool

    @Environment(AppState.self)
    private var appState

    private static let clearOptions: [(label: String, days: Int)] = [
        ("Older than 2 weeks", 14),
        ("Older than 1 month", 30),
        ("Older than 3 months", 90),
        ("Older than 6 months", 180),
    ]

    var body: some ToolbarContent {
        ToolbarItem(placement: .principal) {
            projectPicker.frame(width: 260)
        }
        ToolbarItemGroup(placement: .primaryAction) {
            ConfigFilterField(searchQuery: $filterQuery, placeholder: "Search sessions\u{2026}")
                .frame(width: 200)

            clearMenu

            Button {
                withAnimation(.easeInOut(duration: 0.25)) {
                    appState.toggleConfigLayout(for: screenID)
                }
            } label: {
                Image(systemName: appState.configLayout(for: screenID) == .grid ? "list.bullet" : "square.grid.2x2")
                    .frame(width: 16, height: 16)
                    .contentTransition(.symbolEffect(.replace))
            }
            .help("Toggle layout")
        }
    }

    private var clearMenu: some View {
        Menu {
            Section("Clear History") {
                ForEach(Self.clearOptions, id: \.days) { option in
                    Button(option.label) { clearOlderThanDays = option.days }
                }
            }
        } label: {
            Image(systemName: "trash")
                .foregroundStyle(SessionTheme.Colors.textTertiary)
        }
        .menuStyle(.borderlessButton)
        .menuIndicator(.hidden)
        .frame(width: 24)
        .disabled(!hasEntries)
        .help("Clear old prompts")
    }

    private var projectPicker: some View {
        Menu {
            Button {
                selectedProject = nil
            } label: {
                if selectedProject == nil {
                    Label("All Projects", systemImage: "checkmark")
                } else {
                    Text("All Projects")
                }
            }

            Divider()

            ForEach(allProjects, id: \.self) { project in
                Button {
                    selectedProject = project
                } label: {
                    let name = (project as NSString).lastPathComponent
                    if selectedProject == project {
                        Label(name, systemImage: "checkmark")
                    } else {
                        Text(name)
                    }
                }
            }
        } label: {
            HStack(spacing: SessionTheme.Spacing.sm) {
                Image(systemName: "line.3.horizontal.decrease.circle")
                    .font(SessionTheme.Typography.caption)
                    .foregroundStyle(
                        selectedProject != nil
                            ? SessionTheme.Colors.accent
                            : SessionTheme.Colors.textTertiary
                    )
                Text(selectedProject.map { ($0 as NSString).lastPathComponent } ?? "All Projects")
                    .font(SessionTheme.Typography.caption)
                    .foregroundStyle(SessionTheme.Colors.textPrimary)
                    .lineLimit(1)
            }
            .padding(.horizontal, SessionTheme.Spacing.md)
            .padding(.vertical, SessionTheme.Spacing.sm)
        }
        .menuStyle(.borderlessButton)
        .menuIndicator(.hidden)
    }
}
