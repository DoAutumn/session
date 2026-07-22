import MarkdownUI
import SwiftUI

struct SystemContentView: View {
    let blocks: [SystemContentParser.SystemBlock]

    @State
    private var isExpanded = false

    @Environment(\.accessibilityReduceMotion)
    private var reduceMotion

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Divider()
                .opacity(0.3)
                .padding(.bottom, SessionTheme.Spacing.sm)

            Button {
                withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.2)) {
                    isExpanded.toggle()
                }
            } label: {
                HStack(spacing: SessionTheme.Spacing.xs) {
                    Image(systemName: "info.circle")
                        .font(SessionTheme.Typography.micro)

                    Text("System context (\(blocks.count))")
                        .font(SessionTheme.Typography.tiny)

                    Image(systemName: "chevron.down")
                        .font(SessionTheme.Typography.picoSemibold)
                        .rotationEffect(.degrees(isExpanded ? 0 : -90))
                }
                .foregroundStyle(SessionTheme.Colors.textTertiary)
                .padding(.horizontal, SessionTheme.Spacing.md)
                .padding(.vertical, SessionTheme.Spacing.xs)
                .background(
                    Capsule()
                        .fill(SessionTheme.Colors.bgCode.opacity(0.5))
                        .overlay(
                            Capsule()
                                .stroke(SessionTheme.Colors.borderSubtle)
                        )
                )
            }
            .buttonStyle(.plain)
            .onAppear {
                isExpanded = UserDefaults.standard.bool(forKey: "autoExpandBlocks")
            }

            if isExpanded {
                VStack(alignment: .leading, spacing: SessionTheme.Spacing.sm) {
                    ForEach(blocks) { block in
                        VStack(alignment: .leading, spacing: SessionTheme.Spacing.xs) {
                            Text(block.tagName)
                                .font(SessionTheme.Typography.codeMicro)
                                .foregroundStyle(SessionTheme.Colors.accent)
                                .padding(.horizontal, SessionTheme.Spacing.xs)
                                .padding(.vertical, 1)
                                .background(
                                    RoundedRectangle(cornerRadius: SessionTheme.Radius.xs)
                                        .fill(SessionTheme.Colors.accentDim)
                                )

                            SystemBlockContentView(content: block.content)
                        }
                    }
                }
                .padding(SessionTheme.Spacing.md)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    RoundedRectangle(cornerRadius: SessionTheme.Radius.sm)
                        .fill(SessionTheme.Colors.bgCode)
                        .overlay(
                            RoundedRectangle(cornerRadius: SessionTheme.Radius.sm)
                                .stroke(SessionTheme.Colors.borderSubtle)
                        )
                )
                .padding(.top, SessionTheme.Spacing.sm)
            }
        }
        .padding(.top, SessionTheme.Spacing.md)
    }
}

// MARK: - Block Content (parses inner XML fields)

private struct SystemBlockContentView: View {
    let content: String

    @AppStorage("parseMarkdownInResults")
    private var parseMarkdown = true

    private var innerParsed: SystemContentParser.Result {
        SystemContentParser.parse(content)
    }

    var body: some View {
        let parsed = innerParsed

        if !parsed.systemBlocks.isEmpty {
            VStack(alignment: .leading, spacing: SessionTheme.Spacing.xs) {
                if !parsed.userText.isEmpty {
                    fieldValue(parsed.userText)
                }

                ForEach(parsed.systemBlocks) { field in
                    VStack(alignment: .leading, spacing: SessionTheme.Spacing.xxs) {
                        Text(field.tagName)
                            .font(SessionTheme.Typography.codeNano)
                            .foregroundStyle(SessionTheme.Colors.textTertiary.opacity(0.7))

                        fieldValue(field.content)
                    }
                }
            }
        } else {
            fieldValue(content)
        }
    }

    @ViewBuilder
    private func fieldValue(_ text: String) -> some View {
        let beautified = JSONBeautifier.beautify(text)

        if parseMarkdown {
            Markdown(beautified)
                .markdownTheme(.session)
                .textSelection(.enabled)
                .linkCursorIfNeeded(beautified)
        } else {
            Text(beautified)
                .font(SessionTheme.Typography.tiny)
                .foregroundStyle(SessionTheme.Colors.textTertiary)
                .lineSpacing(SessionTheme.Spacing.xxs)
                .textSelection(.enabled)
        }
    }
}
