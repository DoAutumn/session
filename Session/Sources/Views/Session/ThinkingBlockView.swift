import SwiftUI

struct ThinkingBlockView: View {
    let text: String

    private static let truncatedLineCount = 50

    @AppStorage("wrapCodeLines")
    private var wrapLines = true

    @State
    private var isExpanded = false

    @State
    private var showAll = false

    @State
    private var copied = false

    @State
    private var isContentHovered = false

    @State
    private var isButtonsHovered = false

    @Environment(\.accessibilityReduceMotion)
    private var reduceMotion

    private var lines: [String] { text.components(separatedBy: "\n") }
    private var isTruncatable: Bool { lines.count > Self.truncatedLineCount }

    private var buttonOpacity: Double {
        isButtonsHovered ? 1.0 : (isContentHovered ? 0.15 : 0.5)
    }

    private var displayedText: String {
        if !showAll, isTruncatable {
            return lines.prefix(Self.truncatedLineCount).joined(separator: "\n")
        }
        return text
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button {
                withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.2)) {
                    isExpanded.toggle()
                }
            } label: {
                HStack(spacing: SessionTheme.Spacing.xs) {
                    Image(systemName: "brain.head.profile")
                        .font(SessionTheme.Typography.micro)
                        .symbolRenderingMode(.hierarchical)
                        .breatheSymbolEffect(isActive: !reduceMotion && isExpanded)

                    Text("Thinking")
                        .font(SessionTheme.Typography.tiny)

                    Image(systemName: "chevron.down")
                        .font(SessionTheme.Typography.picoSemibold)
                        .rotationEffect(.degrees(isExpanded ? 0 : -90))
                }
                .foregroundStyle(SessionTheme.Colors.purple)
                .padding(.horizontal, SessionTheme.Spacing.md)
                .padding(.vertical, SessionTheme.Spacing.xs)
                .background(
                    Capsule()
                        .fill(SessionTheme.Colors.purple.opacity(0.08))
                        .overlay(
                            Capsule()
                                .stroke(SessionTheme.Colors.purple.opacity(0.2))
                        )
                )
            }
            .buttonStyle(.plain)
            .onAppear {
                isExpanded = UserDefaults.standard.bool(forKey: "autoExpandBlocks")
            }

            if isExpanded {
                VStack(alignment: .leading, spacing: 0) {
                    ZStack(alignment: .topTrailing) {
                        thinkingContent
                            .padding(SessionTheme.Spacing.md)

                        HStack(spacing: SessionTheme.Spacing.xs) {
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
                                showAll.toggle()
                            }
                        } label: {
                            Text(showAll ? "Show less" : "Show all \(lines.count) lines")
                                .font(SessionTheme.Typography.tiny)
                                .foregroundStyle(SessionTheme.Colors.purple)
                                .frame(maxWidth: .infinity, alignment: .center)
                                .padding(.vertical, SessionTheme.Spacing.xs)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .background(SessionTheme.Colors.bgCode)
                .clipShape(RoundedRectangle(cornerRadius: SessionTheme.Radius.sm))
                .overlay(
                    RoundedRectangle(cornerRadius: SessionTheme.Radius.sm)
                        .stroke(SessionTheme.Colors.purple.opacity(0.15))
                )
                .padding(.top, SessionTheme.Spacing.sm)
            }
        }
    }

    @ViewBuilder
    private var thinkingContent: some View {
        let codeText = Text(displayedText)
            .font(SessionTheme.Typography.code)
            .foregroundStyle(SessionTheme.Colors.textTertiary)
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
            NSPasteboard.general.setString(text, forType: .string)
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
}
