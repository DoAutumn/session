@preconcurrency import MarkdownUI
import SwiftUI

struct ConfigItemDetailView<Badges: View>: View {
    let title: String
    let icon: String
    let iconColor: Color
    let markdownBody: String
    let filePath: String?
    let scope: ConfigScope?
    @ViewBuilder
    let badges: () -> Badges

    init(
        title: String,
        icon: String,
        iconColor: Color,
        markdownBody: String,
        filePath: String?,
        scope: ConfigScope? = nil,
        @ViewBuilder badges: @escaping () -> Badges
    ) {
        self.title = title
        self.icon = icon
        self.iconColor = iconColor
        self.markdownBody = markdownBody
        self.filePath = filePath
        self.scope = scope
        self.badges = badges
    }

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
                Image(systemName: icon)
                    .font(SessionTheme.Typography.headingSmall)
                    .foregroundStyle(iconColor)
                    .frame(width: 36, height: 36)
                    .background(
                        RoundedRectangle(cornerRadius: SessionTheme.Radius.md)
                            .fill(iconColor.opacity(0.15))
                    )

                VStack(alignment: .leading, spacing: SessionTheme.Spacing.xxs) {
                    Text(title)
                        .font(SessionTheme.Typography.heading)
                        .foregroundStyle(SessionTheme.Colors.textPrimary)

                    HStack(spacing: SessionTheme.Spacing.sm) {
                        if let scope {
                            ConfigScopeBadge(scope: scope)
                        }
                        badges()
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
        if markdownBody.isEmpty {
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
                        Markdown(markdownBody)
                            .markdownTheme(.session)
                    } else {
                        Text(markdownBody)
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
