import MarkdownUI
import SwiftUI

struct SessionDetailView: View {
    let session: Session

    private static let pageSize = 20

    @State
    private var visibleCount: Int = SessionDetailView.pageSize

    @State
    private var showScrollToBottom = false

    @State
    private var isLoadingMore = false

    @State
    private var scrollAnchorId: String?

    @State
    private var initialScrollDone = false

    @State
    private var isSimplified = true

    @State
    private var todos: [SessionTodo] = []

    @State
    private var facets: SessionFacets?

    @Environment(AppState.self)
    private var appState

    @Environment(\.provider)
    private var provider

    @Environment(\.todoLoader)
    private var todoLoader

    @Environment(\.facetsLoader)
    private var facetsLoader

    private var filteredMessages: [Message] {
        var messages = session.messages

        // Simplified mode: only user prompts + assistant text responses
        if isSimplified {
            messages = messages.filter { msg in
                switch msg.role {
                case .user:
                    return msg.isUserPrompt
                case .assistant:
                    return msg.textAndToolSegments.contains { if case .text = $0 { return true }; return false }
                default:
                    return false
                }
            }
        }

        // Text search filter
        let query = appState.sessionSearchQuery.trimmingCharacters(in: .whitespaces).lowercased()
        if !query.isEmpty {
            messages = messages.filter { $0.textContent.lowercased().contains(query) }
        }

        // Tool type filter
        let filters = appState.activeToolFilters
        if !filters.isEmpty {
            let allMessages = messages
            var kept = Set<String>()

            // Keep assistant messages that contain matching tools
            for (index, message) in allMessages.enumerated() where message.role == .assistant {
                let hasMatch = message.toolBlocks.contains { filters.contains($0.name) }
                if hasMatch {
                    kept.insert(message.id)
                    // Also keep the preceding user message for context
                    if index > 0, allMessages[index - 1].role == .user {
                        kept.insert(allMessages[index - 1].id)
                    }
                }
            }

            messages = messages.filter { kept.contains($0.id) }
        }

        return messages
    }

    private var sessionToolNames: [String] {
        var seen = Set<String>()
        var ordered: [String] = []
        for message in session.messages where message.role == .assistant {
            for tool in message.toolBlocks where seen.insert(tool.name).inserted {
                ordered.append(tool.name)
            }
        }
        return ordered
    }

    var body: some View {
        VStack(spacing: 0) {
            sessionHeader
            if appState.isToolFilterActive {
                toolFilterBar
            }
            if !todos.isEmpty {
                SessionTodosView(todos: todos)
                    .padding(.horizontal, SessionTheme.Spacing.md)
                    .padding(.top, SessionTheme.Spacing.sm)
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
            if let facets {
                SessionFacetsCard(facets: facets)
                    .padding(.horizontal, SessionTheme.Spacing.md)
                    .padding(.top, SessionTheme.Spacing.sm)
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
            messagesList
        }
        .animation(.easeInOut(duration: 0.2), value: appState.isToolFilterActive)
        .animation(.easeInOut(duration: 0.2), value: todos.isEmpty)
        .animation(.easeInOut(duration: 0.2), value: facets != nil)
        .background(SessionTheme.Colors.bgApp)
        .onChange(of: session.id) {
            visibleCount = Self.pageSize
            initialScrollDone = false
            scrollAnchorId = nil
            loadTodos()
            loadFacets()
        }
        .task {
            loadTodos()
            loadFacets()
        }
    }

    private func loadTodos() {
        let sessionId = session.id
        let loader = todoLoader
        todos = loader.loadTodos(for: sessionId)
    }

    private func loadFacets() {
        let sessionId = session.id
        let loader = facetsLoader
        facets = loader.loadFacets(for: sessionId)
    }

    // MARK: - Header

    private var sessionHeader: some View {
        VStack(alignment: .leading, spacing: SessionTheme.Spacing.sm) {
            HStack(spacing: SessionTheme.Spacing.md) {
                Image(systemName: "rectangle.stack.fill")
                    .font(SessionTheme.Typography.headingSmall)
                    .foregroundStyle(SessionTheme.Colors.accent)
                    .frame(width: 36, height: 36)
                    .background(
                        RoundedRectangle(cornerRadius: SessionTheme.Radius.md)
                            .fill(SessionTheme.Colors.accent.opacity(0.15))
                    )

                VStack(alignment: .leading, spacing: SessionTheme.Spacing.xxs) {
                    Text(session.title)
                        .font(SessionTheme.Typography.heading)
                        .foregroundStyle(SessionTheme.Colors.textPrimary)
                        .lineLimit(2)

                    HStack(spacing: SessionTheme.Spacing.xs) {
                        if let model = session.model {
                            Text(model)
                                .font(SessionTheme.Typography.tiny)
                                .foregroundStyle(SessionTheme.Colors.textTertiary)
                                .padding(.horizontal, SessionTheme.Spacing.sm)
                                .padding(.vertical, SessionTheme.Spacing.xxs)
                                .background(
                                    Capsule().fill(SessionTheme.Colors.bgElevated)
                                )
                        }

                        if session.totalTokens > 0 {
                            Text("\(session.totalTokens.formattedTokens) tokens")
                                .font(SessionTheme.Typography.tiny)
                                .foregroundStyle(SessionTheme.Colors.textTertiary)
                                .padding(.horizontal, SessionTheme.Spacing.sm)
                                .padding(.vertical, SessionTheme.Spacing.xxs)
                                .background(
                                    Capsule().fill(SessionTheme.Colors.bgElevated)
                                )
                        }
                    }
                }

                Spacer()

                Button {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        isSimplified.toggle()
                    }
                } label: {
                    Image(systemName: isSimplified ? "eye" : "eye.slash")
                        .font(SessionTheme.Typography.small)
                        .foregroundStyle(isSimplified ? SessionTheme.Colors.textTertiary : SessionTheme.Colors.accent)
                        .frame(width: 30, height: 30)
                        .background(
                            RoundedRectangle(cornerRadius: SessionTheme.Radius.sm)
                                .fill(isSimplified ? Color.clear : SessionTheme.Colors.accentDim)
                        )
                }
                .buttonStyle(.plain)
                .help(isSimplified ? "Show full content" : "Simplified view")
            }

            Text(
                "\(session.projectName) · \(session.timeAgo) · \(session.turnCount) \(session.turnCount == 1 ? "turn" : "turns")"
            )
            .font(SessionTheme.Typography.caption)
            .foregroundStyle(SessionTheme.Colors.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, SessionTheme.Spacing.xxxl)
        .padding(.vertical, SessionTheme.Spacing.xl)
        .overlay(alignment: .bottom) {
            Divider().opacity(0.3)
        }
    }

    // MARK: - Tool Filter Bar

    private var toolFilterBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: SessionTheme.Spacing.sm) {
                ForEach(sessionToolNames, id: \.self) { toolName in
                    let isActive = appState.activeToolFilters.contains(toolName)
                    Button {
                        if isActive {
                            appState.activeToolFilters.remove(toolName)
                        } else {
                            appState.activeToolFilters.insert(toolName)
                        }
                    } label: {
                        HStack(spacing: SessionTheme.Spacing.xs) {
                            Image(systemName: provider.toolIcon(for: toolName))
                                .font(SessionTheme.Typography.micro)
                            Text(provider.toolDisplayName(for: toolName))
                                .font(SessionTheme.Typography.tiny)
                                .fontWeight(.medium)
                        }
                        .padding(.horizontal, SessionTheme.Spacing.md)
                        .padding(.vertical, 5)
                        .foregroundStyle(isActive ? SessionTheme.Colors.accent : SessionTheme.Colors.textSecondary)
                        .background(
                            RoundedRectangle(cornerRadius: SessionTheme.Radius.sm)
                                .fill(isActive ? SessionTheme.Colors.accentDim : SessionTheme.Colors.bgCard)
                                .overlay(
                                    RoundedRectangle(cornerRadius: SessionTheme.Radius.sm)
                                        .stroke(
                                            isActive
                                                ? SessionTheme.Colors.accent.opacity(0.3)
                                                : SessionTheme.Colors.border
                                        )
                                )
                        )
                    }
                    .buttonStyle(.plain)
                }

                if !appState.activeToolFilters.isEmpty {
                    Button {
                        appState.activeToolFilters.removeAll()
                    } label: {
                        Text("Clear")
                            .font(SessionTheme.Typography.tiny)
                            .foregroundStyle(SessionTheme.Colors.textTertiary)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, SessionTheme.Spacing.lg)
        }
        .padding(.vertical, SessionTheme.Spacing.sm)
        .background {
            GlassBackground(in: .rect(cornerRadius: SessionTheme.Radius.sm))
        }
        .overlay {
            RoundedRectangle(cornerRadius: SessionTheme.Radius.sm)
                .stroke(SessionTheme.Colors.border.opacity(0.3), lineWidth: 0.5)
        }
        .padding(.horizontal, SessionTheme.Spacing.md)
        .padding(.top, SessionTheme.Spacing.xs)
        .transition(.move(edge: .top).combined(with: .opacity))
    }

    // MARK: - Messages

    private var messagesList: some View {
        GeometryReader { geo in
            ScrollViewReader { proxy in
                ScrollView {
                    let messages = filteredMessages
                    if messages.isEmpty {
                        emptyState
                    } else {
                        let bubbleWidth = (geo.size.width - SessionTheme.Spacing.xxxl * 2) * 0.75
                        let startIndex = max(0, messages.count - visibleCount)
                        let visible = Array(messages[startIndex...])
                        let hasOlder = startIndex > 0
                        let toolResults = Self.buildToolResultLookup(session.messages)

                        LazyVStack(spacing: SessionTheme.Spacing.lg) {
                            // Top sentinel: triggers loading older messages when it scrolls into view
                            if hasOlder {
                                Color.clear
                                    .frame(height: 1)
                                    .id("session-top")
                                    .onAppear {
                                        guard !isLoadingMore else { return }
                                        let anchorId = visible.first?.id
                                        isLoadingMore = true
                                        visibleCount += Self.pageSize
                                        // Next run loop: layout has updated, scroll to keep anchor in place
                                        DispatchQueue.main.async {
                                            if let anchorId {
                                                proxy.scrollTo(anchorId, anchor: .top)
                                            }
                                            isLoadingMore = false
                                        }
                                    }

                                HStack {
                                    Spacer()
                                    ProgressView()
                                        .controlSize(.small)
                                        .opacity(isLoadingMore ? 1 : 0)
                                    Spacer()
                                }
                                .frame(height: 24)
                            }

                            let query = appState.sessionSearchQuery.trimmingCharacters(in: .whitespaces)
                            ForEach(Array(visible.enumerated()), id: \.element.id) { index, message in
                                BubbleRow(
                                    message: message,
                                    turnNumber: startIndex + index + 1,
                                    maxBubbleWidth: bubbleWidth,
                                    toolResults: toolResults,
                                    highlightQuery: query,
                                    activeToolFilters: appState.activeToolFilters,
                                    isSimplified: isSimplified
                                )
                            }
                        }
                        .padding(SessionTheme.Spacing.xxxl)
                    }

                    Color.clear
                        .frame(height: 1)
                        .id("bottom")
                }
                .trackScrollToBottom($showScrollToBottom)
                .task(id: session.id) {
                    // Reset per-session state
                    visibleCount = Self.pageSize
                    showScrollToBottom = false
                    initialScrollDone = false
                    // Wait for layout to complete before scrolling to bottom
                    try? await Task.sleep(nanoseconds: 150_000_000)
                    proxy.scrollTo("bottom", anchor: .bottom)
                    initialScrollDone = true
                }
                .overlay(alignment: .bottom) {
                    if showScrollToBottom {
                        Button {
                            withAnimation(.easeInOut(duration: 0.4)) {
                                proxy.scrollTo("bottom", anchor: .bottom)
                            }
                        } label: {
                            Image(systemName: "arrow.down")
                                .font(SessionTheme.Typography.bodyMedium)
                                .foregroundStyle(SessionTheme.Colors.textSecondary)
                                .frame(width: 36, height: 36)
                                .background { GlassBackground(in: .circle) }
                                .overlay {
                                    Circle().stroke(SessionTheme.Colors.border.opacity(0.3), lineWidth: 0.5)
                                }
                        }
                        .buttonStyle(.plain)
                        .padding(.bottom, SessionTheme.Spacing.md)
                        .transition(.opacity.combined(with: .scale(scale: 0.8)))
                    }
                }
                .animation(.easeInOut(duration: 0.2), value: showScrollToBottom)
                .animation(.easeInOut(duration: 0.2), value: isLoadingMore)
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: SessionTheme.Spacing.md) {
            Image(systemName: "text.bubble")
                .font(SessionTheme.Typography.heroTitle)
                .foregroundStyle(SessionTheme.Colors.textTertiary)

            Text("No messages to display")
                .font(SessionTheme.Typography.bodyMedium)
                .foregroundStyle(SessionTheme.Colors.textSecondary)

            if let preview = session.preview {
                Text(preview)
                    .font(SessionTheme.Typography.caption)
                    .foregroundStyle(SessionTheme.Colors.textTertiary)
                    .multilineTextAlignment(.center)
                    .lineLimit(6)
                    .frame(maxWidth: 400)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 80)
    }

    private static func buildToolResultLookup(_ messages: [Message]) -> [String: ToolResult] {
        var lookup: [String: ToolResult] = [:]
        for message in messages where message.role == .user {
            for result in message.toolResultBlocks {
                lookup[result.toolUseId] = result
            }
        }
        return lookup
    }
}

// MARK: - Bubble Row

private struct BubbleRow: View {
    let message: Message
    let turnNumber: Int
    let maxBubbleWidth: CGFloat
    let toolResults: [String: ToolResult]
    var highlightQuery: String = ""
    var activeToolFilters: Set<String> = []
    var isSimplified: Bool = false

    @Environment(\.provider)
    private var provider

    var body: some View {
        switch message.role {
        case .user:
            if message.isUserPrompt {
                UserBubble(
                    message: message,
                    turnNumber: turnNumber,
                    maxBubbleWidth: maxBubbleWidth,
                    highlightQuery: highlightQuery
                )
            } else {
                // Injected content (tool results, skill bodies, interrupt notices):
                // render inline on the Claude side without a "You" label.
                ToolResultsRow(
                    message: message,
                    maxBubbleWidth: maxBubbleWidth
                )
            }
        case .assistant:
            AssistantBubble(
                message: message,
                turnNumber: turnNumber,
                maxBubbleWidth: maxBubbleWidth,
                provider: provider,
                toolResults: toolResults,
                highlightQuery: highlightQuery,
                activeToolFilters: activeToolFilters,
                isSimplified: isSimplified
            )
        case .system:
            EmptyView()
        }
    }
}

// MARK: - User Bubble (right-aligned)

private struct UserBubble: View {
    let message: Message
    let turnNumber: Int
    let maxBubbleWidth: CGFloat
    var highlightQuery: String = ""

    @State
    private var isFormatted = true

    private var isHighlighting: Bool { !highlightQuery.isEmpty }

    var body: some View {
        let parsed = SystemContentParser.parse(message.textContent)

        HStack {
            Spacer(minLength: 0)

            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: SessionTheme.Spacing.sm) {
                    Text("You")
                        .font(SessionTheme.Typography.smallBold)
                        .foregroundStyle(SessionTheme.Colors.textTertiary)

                    Text(message.timestamp, style: .time)
                        .font(SessionTheme.Typography.tiny)
                        .foregroundStyle(SessionTheme.Colors.textTertiary)

                    Text("#\(turnNumber)")
                        .font(SessionTheme.Typography.tiny)
                        .foregroundStyle(SessionTheme.Colors.textTertiary.opacity(0.6))
                }
                .padding(.bottom, SessionTheme.Spacing.sm)

                if !parsed.userText.isEmpty {
                    if isHighlighting {
                        Text(highlightedAttributedString(parsed.userText, query: highlightQuery))
                            .font(SessionTheme.Typography.body)
                            .foregroundStyle(SessionTheme.Colors.textPrimary)
                            .lineSpacing(SessionTheme.Spacing.xs)
                            .textSelection(.enabled)
                    } else if isFormatted {
                        Markdown(parsed.userText)
                            .markdownTheme(.session)
                            .textSelection(.enabled)
                            .linkCursorIfNeeded(parsed.userText)
                    } else {
                        Text(parsed.userText)
                            .font(SessionTheme.Typography.body)
                            .foregroundStyle(SessionTheme.Colors.textPrimary)
                            .lineSpacing(SessionTheme.Spacing.xs)
                            .textSelection(.enabled)
                    }
                } else if !message.toolResultBlocks.isEmpty {
                    ForEach(message.toolResultBlocks) { result in
                        ToolResultBlock(result: result)
                    }
                }

                if !parsed.systemBlocks.isEmpty {
                    SystemContentView(blocks: parsed.systemBlocks)
                }
            }
            .padding(SessionTheme.Spacing.lg)
            .frame(width: maxBubbleWidth, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: SessionTheme.Radius.md)
                    .fill(SessionTheme.Colors.bgElevated)
                    .overlay(
                        RoundedRectangle(cornerRadius: SessionTheme.Radius.md)
                            .stroke(SessionTheme.Colors.border)
                    )
            )
            .bubbleActions(
                text: copyableText(parsed: parsed),
                message: message,
                isFormatted: $isFormatted,
                showActions: !parsed.userText.isEmpty
            )
        }
    }

    private func copyableText(parsed: SystemContentParser.Result) -> String {
        if !parsed.userText.isEmpty {
            return parsed.userText
        }
        return message.toolResultBlocks
            .map(\.content)
            .joined(separator: "\n\n")
    }
}

// MARK: - Injected Content Row (non-user-prompt messages rendered inline, no "You" label)

private struct ToolResultsRow: View {
    let message: Message
    let maxBubbleWidth: CGFloat

    var body: some View {
        HStack(alignment: .top, spacing: SessionTheme.Spacing.md) {
            Spacer().frame(width: 28) // align with Claude's content column

            VStack(alignment: .leading, spacing: SessionTheme.Spacing.xs) {
                // Tool results (expandable blocks)
                ForEach(message.toolResultBlocks) { result in
                    ToolResultBlock(result: result)
                }
                // Injected text (skill bodies, interrupt notices, etc.)
                if !message.toolResultBlocks.isEmpty || !message.textContent.isEmpty {
                    if message.toolResultBlocks.isEmpty, !message.textContent.isEmpty {
                        InjectedTextBlock(text: message.textContent)
                    }
                }
            }
            .frame(maxWidth: maxBubbleWidth)

            Spacer(minLength: 0)
        }
    }
}

private struct InjectedTextBlock: View {
    let text: String

    @State private var isExpanded = false

    private var isLong: Bool { text.count > 200 }

    private var preview: String {
        let lines = text.components(separatedBy: .newlines)
        return lines.prefix(2).joined(separator: " ").trimmingCharacters(in: .whitespaces)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button {
                withAnimation(.easeInOut(duration: 0.2)) { isExpanded.toggle() }
            } label: {
                HStack(spacing: SessionTheme.Spacing.sm) {
                    Image(systemName: "info.circle")
                        .font(SessionTheme.Typography.tiny)
                        .foregroundStyle(SessionTheme.Colors.textTertiary)

                    Text(isLong ? preview : text)
                        .font(SessionTheme.Typography.codeSmall)
                        .foregroundStyle(SessionTheme.Colors.textTertiary)
                        .lineLimit(isLong ? 1 : 3)
                        .frame(maxWidth: .infinity, alignment: .leading)

                    if isLong {
                        Image(systemName: "chevron.right")
                            .font(SessionTheme.Typography.nanoSemibold)
                            .foregroundStyle(SessionTheme.Colors.textTertiary)
                            .rotationEffect(.degrees(isExpanded ? 90 : 0))
                    }
                }
                .padding(.horizontal, SessionTheme.Spacing.md)
                .padding(.vertical, SessionTheme.Spacing.xs)
            }
            .buttonStyle(.plain)
            .disabled(!isLong)

            if isLong, isExpanded {
                Divider().opacity(0.3)
                Text(text)
                    .font(SessionTheme.Typography.codeSmall)
                    .foregroundStyle(SessionTheme.Colors.textSecondary)
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(SessionTheme.Spacing.md)
                    .background(SessionTheme.Colors.bgCode)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: SessionTheme.Radius.md))
        .overlay(
            RoundedRectangle(cornerRadius: SessionTheme.Radius.md)
                .stroke(SessionTheme.Colors.border.opacity(0.5))
        )
    }
}

// MARK: - Tool Result Block (inside user bubbles)

private struct ToolResultBlock: View {
    let result: ToolResult

    private static let truncatedLineCount = 80

    @AppStorage("wrapCodeLines")
    private var wrapLines = true

    @State
    private var isExpanded = false

    @State
    private var showAllLines = false

    @State
    private var showRawContent = true

    @State
    private var copied = false

    @State
    private var isContentHovered = false

    @State
    private var isButtonsHovered = false

    private var buttonOpacity: Double {
        isButtonsHovered ? 1.0 : (isContentHovered ? 0.15 : 0.5)
    }

    private var isMarkdownContent: Bool { true }

    private var formattedContent: String { JSONBeautifier.beautify(result.content) }
    private var contentLines: [String] { formattedContent.components(separatedBy: "\n") }
    private var isTruncatable: Bool { contentLines.count > Self.truncatedLineCount }

    private var displayedContent: String {
        if !showAllLines, isTruncatable {
            return contentLines.prefix(Self.truncatedLineCount).joined(separator: "\n")
        }
        return formattedContent
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button {
                withAnimation(.easeInOut(duration: 0.2)) {
                    isExpanded.toggle()
                }
            } label: {
                HStack(spacing: SessionTheme.Spacing.sm) {
                    Image(systemName: result.isError ? "exclamationmark.triangle" : "checkmark.circle")
                        .font(SessionTheme.Typography.tiny)
                        .foregroundStyle(result.isError ? SessionTheme.Colors.red : SessionTheme.Colors.green)

                    Text("Tool result")
                        .font(SessionTheme.Typography.smallBold)
                        .foregroundStyle(SessionTheme.Colors.textTertiary)

                    Spacer()

                    Text(result.isError ? "ERROR" : "OK")
                        .font(SessionTheme.Typography.microSemibold)
                        .textCase(.uppercase)
                        .foregroundStyle(result.isError ? SessionTheme.Colors.red : SessionTheme.Colors.green)
                        .padding(.horizontal, SessionTheme.Spacing.xs)
                        .padding(.vertical, 1)
                        .background(
                            RoundedRectangle(cornerRadius: SessionTheme.Radius.xs)
                                .fill(
                                    (result.isError ? SessionTheme.Colors.red : SessionTheme.Colors.green)
                                        .opacity(0.1)
                                )
                        )

                    Image(systemName: "chevron.right")
                        .font(SessionTheme.Typography.nanoSemibold)
                        .foregroundStyle(SessionTheme.Colors.textTertiary)
                        .rotationEffect(.degrees(isExpanded ? 90 : 0))
                }
                .padding(.horizontal, SessionTheme.Spacing.md)
                .padding(.vertical, SessionTheme.Spacing.xs)
            }
            .buttonStyle(.plain)

            if isExpanded, !result.content.isEmpty {
                Divider().opacity(0.3)

                VStack(spacing: 0) {
                    ZStack(alignment: .topTrailing) {
                        resultContent
                            .padding(SessionTheme.Spacing.md)

                        HStack(spacing: SessionTheme.Spacing.xs) {
                            markdownToggleButton
                            wrapToggleButton
                            copyButton
                        }
                        .opacity(buttonOpacity)
                        .onHover { isButtonsHovered = $0 }
                        .animation(.easeInOut(duration: 0.15), value: buttonOpacity)
                        .padding(SessionTheme.Spacing.sm)
                    }
                    .onHover { isContentHovered = $0 }

                    if isTruncatable {
                        Divider().opacity(0.3)

                        Button {
                            withAnimation(.easeInOut(duration: 0.2)) {
                                showAllLines.toggle()
                            }
                        } label: {
                            Text(showAllLines ? "Show less" : "Show all \(contentLines.count) lines")
                                .font(SessionTheme.Typography.tiny)
                                .foregroundStyle(SessionTheme.Colors.textSecondary)
                                .frame(maxWidth: .infinity, alignment: .center)
                                .padding(.vertical, SessionTheme.Spacing.xs)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .background(SessionTheme.Colors.bgCode)
            }
        }
        .background(SessionTheme.Colors.bgCard)
        .clipShape(RoundedRectangle(cornerRadius: SessionTheme.Radius.sm))
        .overlay(
            RoundedRectangle(cornerRadius: SessionTheme.Radius.sm)
                .stroke(result.isError ? SessionTheme.Colors.red.opacity(0.2) : SessionTheme.Colors.border)
        )
        .onAppear {
            isExpanded = UserDefaults.standard.bool(forKey: "autoExpandBlocks")
        }
    }

    @ViewBuilder
    private var resultContent: some View {
        if isMarkdownContent, !showRawContent {
            Markdown(displayedContent)
                .markdownTheme(.session)
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
        } else {
            let codeText = Text(displayedContent)
                .font(SessionTheme.Typography.code)
                .foregroundStyle(
                    result.isError
                        ? SessionTheme.Colors.red.opacity(0.8)
                        : SessionTheme.Colors.textSecondary
                )
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)

            if wrapLines {
                codeText
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    codeText
                }
            }
        }
    }

    private var markdownToggleButton: some View {
        Button {
            showRawContent.toggle()
        } label: {
            Image(systemName: showRawContent ? "doc.plaintext" : "doc.richtext")
                .font(SessionTheme.Typography.tiny)
                .foregroundStyle(showRawContent ? SessionTheme.Colors.textTertiary : SessionTheme.Colors.accent)
                .contentTransition(.symbolEffect(.replace))
                .frame(width: 26, height: 26)
                .background(
                    RoundedRectangle(cornerRadius: SessionTheme.Radius.sm)
                        .fill(SessionTheme.Colors.bgElevated)
                        .overlay(
                            RoundedRectangle(cornerRadius: SessionTheme.Radius.sm)
                                .stroke(
                                    showRawContent
                                        ? SessionTheme.Colors.border
                                        : SessionTheme.Colors.accent.opacity(0.3)
                                )
                        )
                )
        }
        .buttonStyle(.plain)
        .help(showRawContent ? "Show rendered markdown" : "Show raw content")
    }

    private var wrapToggleButton: some View {
        Button {
            wrapLines.toggle()
        } label: {
            Image(systemName: wrapLines ? "text.word.spacing" : "arrow.right.to.line")
                .font(SessionTheme.Typography.tiny)
                .foregroundStyle(wrapLines ? SessionTheme.Colors.accent : SessionTheme.Colors.textTertiary)
                .contentTransition(.symbolEffect(.replace))
                .frame(width: 26, height: 26)
                .background(
                    RoundedRectangle(cornerRadius: SessionTheme.Radius.sm)
                        .fill(SessionTheme.Colors.bgElevated)
                        .overlay(
                            RoundedRectangle(cornerRadius: SessionTheme.Radius.sm)
                                .stroke(wrapLines ? SessionTheme.Colors.accent.opacity(0.3) : SessionTheme.Colors.border)
                        )
                )
        }
        .buttonStyle(.plain)
        .help(wrapLines ? "Disable line wrapping" : "Enable line wrapping")
    }

    private var copyButton: some View {
        Button {
            NSPasteboard.general.clearContents()
            NSPasteboard.general.setString(result.content, forType: .string)
            copied = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                copied = false
            }
        } label: {
            Image(systemName: copied ? "checkmark" : "doc.on.doc")
                .font(SessionTheme.Typography.tiny)
                .foregroundStyle(copied ? SessionTheme.Colors.green : SessionTheme.Colors.textTertiary)
                .contentTransition(.symbolEffect(.replace))
                .frame(width: 26, height: 26)
                .background(
                    RoundedRectangle(cornerRadius: SessionTheme.Radius.sm)
                        .fill(SessionTheme.Colors.bgElevated)
                        .overlay(
                            RoundedRectangle(cornerRadius: SessionTheme.Radius.sm)
                                .stroke(copied ? SessionTheme.Colors.green.opacity(0.3) : SessionTheme.Colors.border)
                        )
                )
        }
        .buttonStyle(.plain)
        .help("Copy content")
        .animation(.easeInOut(duration: 0.2), value: copied)
    }
}

// MARK: - Assistant Bubble (left-aligned)

private struct AssistantBubble: View {
    let message: Message
    let turnNumber: Int
    let maxBubbleWidth: CGFloat
    let provider: any ProviderDescribing
    let toolResults: [String: ToolResult]
    var highlightQuery: String = ""
    var activeToolFilters: Set<String> = []
    var isSimplified: Bool = false

    var body: some View {
        let segments = message.textAndToolSegments
        VStack(alignment: .leading, spacing: SessionTheme.Spacing.sm) {
            ForEach(
                Array(segments.enumerated()),
                id: \.offset
            ) { index, segment in
                switch segment {
                case let .text(text):
                    HStack(alignment: .top, spacing: SessionTheme.Spacing.md) {
                        if index == 0 {
                            avatarView
                        } else {
                            Spacer().frame(width: 28) // avatar width alignment
                        }
                        AssistantTextBubble(
                            text: text,
                            message: message,
                            isFirst: index == 0,
                            turnNumber: turnNumber,
                            timestamp: message.timestamp,
                            maxBubbleWidth: maxBubbleWidth,
                            provider: provider,
                            highlightQuery: highlightQuery
                        )
                        Spacer(minLength: 0)
                    }
                case let .tools(tools):
                    if !isSimplified {
                        let filtered = activeToolFilters.isEmpty
                            ? tools
                            : tools.filter { activeToolFilters.contains($0.name) }
                        if !filtered.isEmpty {
                            HStack(alignment: .top, spacing: SessionTheme.Spacing.md) {
                                if index == 0 {
                                    avatarView
                                } else {
                                    Spacer().frame(width: 28)
                                }
                                VStack(alignment: .leading, spacing: SessionTheme.Spacing.xs) {
                                    ForEach(filtered) { tool in
                                        ToolBlockView(tool: tool, result: toolResults[tool.id])
                                    }
                                }
                                .frame(maxWidth: maxBubbleWidth)
                                Spacer(minLength: 0)
                            }
                        }
                    }
                case let .thinking(text):
                    if !isSimplified {
                        HStack(alignment: .top, spacing: SessionTheme.Spacing.md) {
                            if index == 0 {
                                avatarView
                            } else {
                                Spacer().frame(width: 28)
                            }
                            ThinkingBlockView(text: text)
                                .frame(maxWidth: maxBubbleWidth, alignment: .leading)
                            Spacer(minLength: 0)
                        }
                    }
                }
            }
        }
    }

    private var avatarView: some View {
        Text(provider.assistantAvatarLetter)
            .font(SessionTheme.Typography.smallBold)
            .foregroundStyle(SessionTheme.Colors.accent)
            .frame(width: 28, height: 28)
            .background(
                RoundedRectangle(cornerRadius: SessionTheme.Radius.sm)
                    .fill(SessionTheme.Colors.accentDim)
            )
    }
}

// MARK: - Assistant Text Bubble

private struct AssistantTextBubble: View {
    let text: String
    let message: Message
    let isFirst: Bool
    let turnNumber: Int
    let timestamp: Date
    let maxBubbleWidth: CGFloat
    let provider: any ProviderDescribing
    var highlightQuery: String = ""

    @State
    private var isFormatted = true

    private var isHighlighting: Bool { !highlightQuery.isEmpty }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if isFirst {
                HStack(spacing: SessionTheme.Spacing.sm) {
                    Text(provider.assistantName)
                        .font(SessionTheme.Typography.smallBold)
                        .foregroundStyle(SessionTheme.Colors.textTertiary)

                    Text(timestamp, style: .time)
                        .font(SessionTheme.Typography.tiny)
                        .foregroundStyle(SessionTheme.Colors.textTertiary)

                    Text("#\(turnNumber)")
                        .font(SessionTheme.Typography.tiny)
                        .foregroundStyle(SessionTheme.Colors.textTertiary.opacity(0.6))
                }
                .padding(.bottom, SessionTheme.Spacing.sm)
            }

            if isHighlighting {
                Text(highlightedAttributedString(text, query: highlightQuery))
                    .font(SessionTheme.Typography.body)
                    .foregroundStyle(SessionTheme.Colors.textPrimary)
                    .lineSpacing(SessionTheme.Spacing.xs)
                    .textSelection(.enabled)
            } else if isFormatted {
                Markdown(text)
                    .markdownTheme(.session)
                    .textSelection(.enabled)
                    .linkCursorIfNeeded(text)
            } else {
                Text(text)
                    .font(SessionTheme.Typography.body)
                    .foregroundStyle(SessionTheme.Colors.textPrimary)
                    .lineSpacing(SessionTheme.Spacing.xs)
                    .textSelection(.enabled)
            }
        }
        .padding(SessionTheme.Spacing.lg)
        .frame(width: maxBubbleWidth, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: SessionTheme.Radius.md)
                .fill(SessionTheme.Colors.bgCard)
                .overlay(
                    RoundedRectangle(cornerRadius: SessionTheme.Radius.md)
                        .stroke(SessionTheme.Colors.border)
                )
        )
        .bubbleActions(text: text, message: message, isFormatted: $isFormatted)
    }
}

// MARK: - Bubble Action Buttons

private struct BubbleActionButtons: View {
    let text: String
    var message: Message?
    @Binding
    var isFormatted: Bool

    @State
    private var copied = false
    @State
    private var markdownCopied = false

    var body: some View {
        HStack(spacing: SessionTheme.Spacing.xs) {
            // Format toggle
            BubbleIconButton(
                icon: isFormatted ? "doc.plaintext" : "doc.richtext",
                isActive: isFormatted,
                activeColor: SessionTheme.Colors.accent
            ) {
                isFormatted.toggle()
            }

            // Copy as Markdown
            if let message {
                BubbleIconButton(
                    icon: markdownCopied ? "checkmark" : "doc.text",
                    isActive: markdownCopied,
                    activeColor: SessionTheme.Colors.green,
                    help: "Copy as Markdown"
                ) {
                    let md = SessionExporter.messageToMarkdown(message)
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(md, forType: .string)
                    markdownCopied = true
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                        markdownCopied = false
                    }
                }
            }

            // Copy raw text
            BubbleIconButton(
                icon: copied ? "checkmark" : "doc.on.doc",
                isActive: copied,
                activeColor: SessionTheme.Colors.green
            ) {
                NSPasteboard.general.clearContents()
                NSPasteboard.general.setString(text, forType: .string)
                copied = true
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                    copied = false
                }
            }
        }
    }
}

private struct BubbleIconButton: View {
    let icon: String
    let isActive: Bool
    let activeColor: Color
    var help: String? = nil
    let action: () -> Void

    @State
    private var isHovered = false

    var body: some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(SessionTheme.Typography.tiny)
                .foregroundStyle(isActive ? activeColor : SessionTheme.Colors.textTertiary)
                .contentTransition(.symbolEffect(.replace))
                .frame(width: 26, height: 26)
                .background(
                    RoundedRectangle(cornerRadius: SessionTheme.Radius.sm)
                        .fill(SessionTheme.Colors.bgElevated)
                        .overlay(
                            RoundedRectangle(cornerRadius: SessionTheme.Radius.sm)
                                .stroke(isActive ? activeColor.opacity(0.3) : SessionTheme.Colors.border)
                        )
                )
        }
        .buttonStyle(.plain)
        .help(help ?? "")
        .onHover { isHovered = $0 }
        .scaleEffect(isHovered ? 1.1 : 1.0)
        .animation(.easeInOut(duration: 0.2), value: isActive)
    }
}

private extension View {
    func bubbleActions(
        text: String,
        message: Message? = nil,
        isFormatted: Binding<Bool>,
        showActions: Bool = true
    ) -> some View {
        BubbleActionsWrapper(text: text, message: message, showActions: showActions, isFormatted: isFormatted) { self }
    }
}

private struct BubbleActionsWrapper<Content: View>: View {
    let text: String
    var message: Message?
    let showActions: Bool
    @Binding
    var isFormatted: Bool
    @ViewBuilder
    let content: Content

    @State
    private var isContentHovered = false

    @State
    private var isButtonsHovered = false

    private var buttonOpacity: Double {
        isButtonsHovered ? 1.0 : (isContentHovered ? 0.15 : 0.5)
    }

    var body: some View {
        if showActions {
            content
                .onHover { isContentHovered = $0 }
                .overlay(alignment: .topTrailing) {
                    BubbleActionButtons(text: text, message: message, isFormatted: $isFormatted)
                        .opacity(buttonOpacity)
                        .onHover { isButtonsHovered = $0 }
                        .animation(.easeInOut(duration: 0.15), value: buttonOpacity)
                        .padding(SessionTheme.Spacing.xs)
                }
        } else {
            content
        }
    }
}

// MARK: - Token Formatting

extension Int {
    var formattedTokens: String {
        let value = Double(self)
        if value >= 1000 {
            return String(format: "%.1fk", value / 1000)
        }
        return "\(self)"
    }
}

// MARK: - Search Highlighting

private func highlightedAttributedString(_ text: String, query: String) -> AttributedString {
    HighlightedText.attributedString(text, query: query)
}

// MARK: - Shell Escaping

extension String {
    var shellEscaped: String {
        "'" + replacingOccurrences(of: "'", with: "'\\''") + "'"
    }
}
