import SwiftUI

struct ConfigEmptyState: View {
    let icon: String
    let message: String
    let hint: String

    var body: some View {
        VStack(spacing: SessionTheme.Spacing.md) {
            Image(systemName: icon)
                .font(SessionTheme.Typography.heroTitle)
                .foregroundStyle(SessionTheme.Colors.textTertiary)

            Text(message)
                .font(SessionTheme.Typography.body)
                .foregroundStyle(SessionTheme.Colors.textSecondary)

            Text(hint)
                .font(SessionTheme.Typography.code)
                .foregroundStyle(SessionTheme.Colors.textTertiary)
                .padding(.horizontal, SessionTheme.Spacing.md)
                .padding(.vertical, SessionTheme.Spacing.sm)
                .background(
                    RoundedRectangle(cornerRadius: SessionTheme.Radius.sm)
                        .fill(SessionTheme.Colors.bgElevated)
                )
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
