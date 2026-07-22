import SwiftUI

struct ShortcutHelpView: View {
    @Environment(\.dismiss)
    private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider().opacity(0.3)
            ScrollView {
                VStack(alignment: .leading, spacing: SessionTheme.Spacing.xl) {
                    globalSection
                    navigationSection
                }
                .padding(SessionTheme.Spacing.xxl)
            }
        }
        .frame(width: 480, height: 560)
        .background(SessionTheme.Colors.bgApp)
        .onKeyPress(.escape) {
            dismiss()
            return .handled
        }
    }

    // MARK: - Header

    private var header: some View {
        HStack {
            Image(systemName: "keyboard")
                .font(SessionTheme.Typography.heading)
                .foregroundStyle(SessionTheme.Colors.accent)
                .symbolRenderingMode(.hierarchical)

            Text("Keyboard Shortcuts")
                .font(SessionTheme.Typography.heading)
                .foregroundStyle(SessionTheme.Colors.textPrimary)

            Spacer()

            Button { dismiss() } label: {
                Image(systemName: "xmark.circle.fill")
                    .font(SessionTheme.Typography.body)
                    .foregroundStyle(SessionTheme.Colors.textTertiary)
            }
            .buttonStyle(.plain)
        }
        .padding(SessionTheme.Spacing.xl)
    }

    // MARK: - Sections

    private var globalSection: some View {
        shortcutSection("Global", icon: "globe") {
            shortcutRow("Universal Search", keys: "\u{2318}K")
            shortcutRow("Toggle Tool Filter", keys: "\u{2318}T")
            shortcutRow("Dismiss / Go Back", keys: "Esc")
        }
    }

    private var navigationSection: some View {
        shortcutSection("Navigation", icon: "arrow.left.arrow.right") {
            shortcutRow("Navigate Back", keys: "\u{2318}[")
            shortcutRow("Navigate Forward", keys: "\u{2318}]")
            shortcutRow("Increase Font", keys: "\u{2318}+")
            shortcutRow("Decrease Font", keys: "\u{2318}\u{2212}")
            shortcutRow("Reset Font", keys: "\u{2318}0")
            shortcutRow("Settings", keys: "\u{2318},")
        }
    }

    // MARK: - Helpers

    private func shortcutSection<Content: View>(
        _ title: String,
        icon: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: SessionTheme.Spacing.sm) {
            HStack(spacing: SessionTheme.Spacing.sm) {
                Image(systemName: icon)
                    .font(SessionTheme.Typography.caption)
                    .foregroundStyle(SessionTheme.Colors.accent)
                    .symbolRenderingMode(.hierarchical)

                Text(title)
                    .font(SessionTheme.Typography.captionMedium)
                    .foregroundStyle(SessionTheme.Colors.textPrimary)
                    .textCase(.uppercase)
                    .tracking(0.5)
            }

            VStack(spacing: SessionTheme.Spacing.xs) {
                content()
            }
            .padding(SessionTheme.Spacing.md)
            .background(
                RoundedRectangle(cornerRadius: SessionTheme.Radius.md)
                    .fill(SessionTheme.Colors.bgCard)
                    .overlay(
                        RoundedRectangle(cornerRadius: SessionTheme.Radius.md)
                            .strokeBorder(SessionTheme.Colors.border.opacity(0.3))
                    )
            )
        }
    }

    private func shortcutRow(_ label: String, keys: String) -> some View {
        HStack {
            Text(label)
                .font(SessionTheme.Typography.caption)
                .foregroundStyle(SessionTheme.Colors.textSecondary)

            Spacer()

            HStack(spacing: SessionTheme.Spacing.xxs) {
                ForEach(keys.components(separatedBy: " / "), id: \.self) { key in
                    Text(key)
                        .font(SessionTheme.Typography.code)
                        .foregroundStyle(SessionTheme.Colors.textPrimary)
                        .padding(.horizontal, SessionTheme.Spacing.sm)
                        .padding(.vertical, SessionTheme.Spacing.xxs)
                        .background(
                            RoundedRectangle(cornerRadius: SessionTheme.Radius.xs)
                                .fill(SessionTheme.Colors.bgElevated)
                        )
                }
            }
        }
    }
}
