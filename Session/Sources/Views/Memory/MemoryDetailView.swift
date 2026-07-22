@preconcurrency import MarkdownUI
import SwiftUI

struct MemoryDetailView: View {
    let memory: MemoryFile

    @Environment(AppState.self)
    private var appState

    @State
    private var isRevealed = false

    var body: some View {
        VStack(spacing: 0) {
            header
            content
        }
        .background(SessionTheme.Colors.bgApp)
        .task {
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
                Image(systemName: memory.isMain ? "brain.head.profile.fill" : "doc.text.fill")
                    .font(SessionTheme.Typography.headingSmall)
                    .foregroundStyle(SessionTheme.Colors.purple)
                    .frame(width: 36, height: 36)
                    .background(
                        RoundedRectangle(cornerRadius: SessionTheme.Radius.md)
                            .fill(SessionTheme.Colors.purple.opacity(0.15))
                    )

                VStack(alignment: .leading, spacing: SessionTheme.Spacing.xxs) {
                    Text(memory.name)
                        .font(SessionTheme.Typography.heading)
                        .foregroundStyle(SessionTheme.Colors.textPrimary)

                    HStack(spacing: SessionTheme.Spacing.sm) {
                        if memory.isMain {
                            ConfigBadge(
                                text: "Entrypoint",
                                fg: SessionTheme.Colors.accent,
                                bg: SessionTheme.Colors.accentDim
                            )
                        }

                        Text(memory.filename)
                            .font(SessionTheme.Typography.code)
                            .foregroundStyle(SessionTheme.Colors.textTertiary)
                            .padding(.horizontal, SessionTheme.Spacing.sm)
                            .padding(.vertical, 3)
                            .background(
                                RoundedRectangle(cornerRadius: SessionTheme.Radius.sm)
                                    .fill(SessionTheme.Colors.bgElevated)
                            )
                    }
                }

                Spacer()
            }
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
    private var content: some View {
        if memory.content.isEmpty {
            VStack(spacing: SessionTheme.Spacing.md) {
                Image(systemName: "doc.text")
                    .font(SessionTheme.Typography.heroTitle)
                    .foregroundStyle(SessionTheme.Colors.textTertiary)
                Text("No content")
                    .font(SessionTheme.Typography.body)
                    .foregroundStyle(SessionTheme.Colors.textSecondary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            ScrollView {
                Group {
                    if appState.configDetailFormatted {
                        Markdown(memory.content)
                            .markdownTheme(.session)
                    } else {
                        Text(memory.content)
                            .font(SessionTheme.Typography.code)
                            .foregroundStyle(SessionTheme.Colors.textSecondary)
                    }
                }
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, SessionTheme.Spacing.xxxl)
                .padding(.vertical, SessionTheme.Spacing.xl)
                .opacity(isRevealed ? 1 : 0)
                .animation(.easeOut(duration: 0.35), value: isRevealed)
            }
        }
    }
}
