import MarkdownUI
import SwiftUI

struct ToolBlockView: View {
    let tool: ToolUse
    var result: ToolResult?

    private static let truncatedLineCount = 80

    @Environment(AppState.self)
    private var appState
    @Environment(\.provider)
    private var provider
    @AppStorage("wrapCodeLines")
    private var wrapLines = true
    @State
    private var isExpanded = false
    @State
    private var showAllLines = false
    @AppStorage("textEditor")
    private var textEditor = PreferredEditor.vscode.rawValue
    @AppStorage("openTerminalOnBash")
    private var openTerminalOnBash = false
    @AppStorage("preferredTerminal")
    private var preferredTerminal = PreferredTerminal.terminal.rawValue
    @State
    private var copied = false
    @State
    private var commandCopied = false
    @State
    private var markdownCopied = false
    @State
    private var showRawContent = true
    @State
    private var isContentHovered = false
    @State
    private var isButtonsHovered = false

    private var buttonOpacity: Double {
        isButtonsHovered ? 1.0 : (isContentHovered ? 0.15 : 0.5)
    }

    private var isError: Bool { result?.isError == true }
    private var preferredEditorName: String { (PreferredEditor(rawValue: textEditor) ?? .vscode).displayName }
    private var preferredTerminalName: String {
        (PreferredTerminal(rawValue: preferredTerminal) ?? .terminal).displayName
    }

    private var isMarkdownContent: Bool { !tool.isBash }

    private var formattedContent: String {
        guard let content = result?.content, !content.isEmpty else { return "" }
        return JSONBeautifier.beautify(content)
    }

    private var contentLines: [String] { formattedContent.components(separatedBy: "\n") }
    private var isTruncatable: Bool { contentLines.count > Self.truncatedLineCount }

    private var displayedContent: String {
        let content = formattedContent
        guard !content.isEmpty else { return "" }
        if !showAllLines, isTruncatable {
            return contentLines.prefix(Self.truncatedLineCount).joined(separator: "\n")
        }
        return content
    }

    var body: some View {
        VStack(spacing: 0) {
            // Header
            Button {
                withAnimation(.easeInOut(duration: 0.2)) {
                    isExpanded.toggle()
                }
            } label: {
                HStack(spacing: SessionTheme.Spacing.sm) {
                    Image(systemName: provider.toolIcon(for: tool.name))
                        .font(SessionTheme.Typography.small)
                        .foregroundStyle(SessionTheme.Colors.textSecondary)

                    Text(provider.toolDisplayName(for: tool.name))
                        .font(SessionTheme.Typography.smallBold)
                        .foregroundStyle(SessionTheme.Colors.textSecondary)

                    if tool.isBash, let command = tool.command {
                        Text("$ \(command)")
                            .font(SessionTheme.Typography.codeSmall)
                            .foregroundStyle(SessionTheme.Colors.textSecondary)
                            .lineLimit(1)
                    } else if let path = tool.filePath {
                        Text(path)
                            .font(SessionTheme.Typography.codeSmall)
                            .foregroundStyle(SessionTheme.Colors.textTertiary)
                            .lineLimit(1)
                    }

                    if let path = tool.filePath, !tool.isBash {
                        Button {
                            let editor = PreferredEditor(rawValue: textEditor) ?? .vscode
                            EditorLauncher.open(filePath: path, editor: editor)
                        } label: {
                            Image(systemName: "arrow.up.forward.square")
                                .font(SessionTheme.Typography.micro)
                                .foregroundStyle(SessionTheme.Colors.textTertiary)
                        }
                        .buttonStyle(.plain)
                        .help("Open in \(preferredEditorName)")
                    }

                    Spacer()

                    Text(tool.isBash ? (isError ? "Exit 1" : "Exit 0") : (isError ? "Error" : "Done"))
                        .font(SessionTheme.Typography.microSemibold)
                        .textCase(.uppercase)
                        .foregroundStyle(isError ? SessionTheme.Colors.red : SessionTheme.Colors.green)
                        .padding(.horizontal, SessionTheme.Spacing.xs)
                        .padding(.vertical, 1)
                        .background(
                            RoundedRectangle(cornerRadius: SessionTheme.Radius.xs)
                                .fill((isError ? SessionTheme.Colors.red : SessionTheme.Colors.green).opacity(0.1))
                        )

                    Image(systemName: "chevron.right")
                        .font(SessionTheme.Typography.nanoSemibold)
                        .foregroundStyle(SessionTheme.Colors.textTertiary)
                        .rotationEffect(.degrees(isExpanded ? 90 : 0))
                }
                .padding(.horizontal, SessionTheme.Spacing.lg)
                .padding(.vertical, SessionTheme.Spacing.sm)
                .background(SessionTheme.Colors.bgElevated)
            }
            .buttonStyle(.plain)

            if isExpanded {
                Divider().opacity(0.3)

                if tool.hasDiffData, let oldStr = tool.oldString, let newStr = tool.newString {
                    EditDiffView(oldString: oldStr, newString: newStr, filePath: tool.filePath)
                } else if let content = result?.content, !content.isEmpty {
                    VStack(spacing: 0) {
                        ZStack(alignment: .topTrailing) {
                            codeContent
                                .padding(SessionTheme.Spacing.lg)

                            HStack(spacing: SessionTheme.Spacing.xs) {
                                if tool.isBash, let command = tool.command {
                                    bashCommandButton(command: command)
                                }
                                if !tool.isBash {
                                    markdownToggleButton
                                }
                                markdownCopyButton
                                wrapToggleButton
                                copyButton(content: content)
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
                } else {
                    Text("No output")
                        .font(SessionTheme.Typography.code)
                        .foregroundStyle(SessionTheme.Colors.textTertiary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(SessionTheme.Spacing.lg)
                        .background(SessionTheme.Colors.bgCode)
                }
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: SessionTheme.Radius.md))
        .overlay(
            RoundedRectangle(cornerRadius: SessionTheme.Radius.md)
                .stroke(isError ? SessionTheme.Colors.red.opacity(0.2) : SessionTheme.Colors.border)
        )
        .onAppear {
            isExpanded = UserDefaults.standard.bool(forKey: "autoExpandBlocks")
        }
        .onChange(of: appState.allBlocksExpanded) {
            withAnimation(.easeInOut(duration: 0.2)) { isExpanded = appState.allBlocksExpanded }
        }
    }

    @ViewBuilder
    private var codeContent: some View {
        if isMarkdownContent, !showRawContent {
            Markdown(displayedContent)
                .markdownTheme(.session)
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
        } else {
            let codeText = Text(displayedContent)
                .font(SessionTheme.Typography.code)
                .foregroundStyle(
                    isError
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

    private var markdownCopyButton: some View {
        Button {
            let md = SessionExporter.toolBlockToMarkdown(tool: tool, result: result)
            NSPasteboard.general.clearContents()
            NSPasteboard.general.setString(md, forType: .string)
            markdownCopied = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                markdownCopied = false
            }
        } label: {
            Image(systemName: markdownCopied ? "checkmark" : "doc.text")
                .font(SessionTheme.Typography.tiny)
                .foregroundStyle(markdownCopied ? SessionTheme.Colors.green : SessionTheme.Colors.textTertiary)
                .contentTransition(.symbolEffect(.replace))
                .frame(width: 26, height: 26)
                .background(
                    RoundedRectangle(cornerRadius: SessionTheme.Radius.sm)
                        .fill(SessionTheme.Colors.bgElevated)
                        .overlay(
                            RoundedRectangle(cornerRadius: SessionTheme.Radius.sm)
                                .stroke(
                                    markdownCopied
                                        ? SessionTheme.Colors.green.opacity(0.3)
                                        : SessionTheme.Colors.border
                                )
                        )
                )
        }
        .buttonStyle(.plain)
        .help("Copy as Markdown")
        .animation(.easeInOut(duration: 0.2), value: markdownCopied)
    }

    private func copyButton(content: String) -> some View {
        Button {
            NSPasteboard.general.clearContents()
            NSPasteboard.general.setString(content, forType: .string)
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
        .animation(.easeInOut(duration: 0.2), value: copied)
    }

    private func bashCommandButton(command: String) -> some View {
        Button {
            NSPasteboard.general.clearContents()
            NSPasteboard.general.setString(command, forType: .string)
            if openTerminalOnBash {
                let terminal = PreferredTerminal(rawValue: preferredTerminal) ?? .terminal
                DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                    TerminalLauncher.open(terminal)
                }
            }
            commandCopied = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                commandCopied = false
            }
        } label: {
            Image(systemName: commandCopied ? "checkmark" : "terminal")
                .font(SessionTheme.Typography.tiny)
                .foregroundStyle(commandCopied ? SessionTheme.Colors.green : SessionTheme.Colors.textTertiary)
                .contentTransition(.symbolEffect(.replace))
                .frame(width: 26, height: 26)
                .background(
                    RoundedRectangle(cornerRadius: SessionTheme.Radius.sm)
                        .fill(SessionTheme.Colors.bgElevated)
                        .overlay(
                            RoundedRectangle(cornerRadius: SessionTheme.Radius.sm)
                                .stroke(
                                    commandCopied
                                        ? SessionTheme.Colors.green.opacity(0.3)
                                        : SessionTheme.Colors.border
                                )
                        )
                )
        }
        .buttonStyle(.plain)
        .help(openTerminalOnBash ? "Copy and open \(preferredTerminalName)" : "Copy command")
        .animation(.easeInOut(duration: 0.2), value: commandCopied)
    }
}
