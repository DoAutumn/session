@preconcurrency import MarkdownUI
import SwiftUI

struct PlanDetailView: View {
    let plan: Plan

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
                Image(systemName: "list.bullet.clipboard.fill")
                    .font(SessionTheme.Typography.headingSmall)
                    .foregroundStyle(SessionTheme.Colors.teal)
                    .frame(width: 36, height: 36)
                    .background(
                        RoundedRectangle(cornerRadius: SessionTheme.Radius.md)
                            .fill(SessionTheme.Colors.teal.opacity(0.15))
                    )

                VStack(alignment: .leading, spacing: SessionTheme.Spacing.xxs) {
                    Text(plan.name)
                        .font(SessionTheme.Typography.heading)
                        .foregroundStyle(SessionTheme.Colors.textPrimary)

                    Text(plan.fileURL.lastPathComponent)
                        .font(SessionTheme.Typography.code)
                        .foregroundStyle(SessionTheme.Colors.textTertiary)
                        .padding(.horizontal, SessionTheme.Spacing.sm)
                        .padding(.vertical, 3)
                        .background(
                            RoundedRectangle(cornerRadius: SessionTheme.Radius.sm)
                                .fill(SessionTheme.Colors.bgElevated)
                        )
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
        if plan.content.isEmpty {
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
                        Markdown(plan.content)
                            .markdownTheme(.session)
                    } else {
                        Text(plan.content)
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
