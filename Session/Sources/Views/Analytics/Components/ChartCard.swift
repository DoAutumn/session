import SwiftUI

struct ChartCard<Content: View>: View {
    let title: String
    let subtitle: String
    @ViewBuilder
    let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: SessionTheme.Spacing.md) {
            VStack(alignment: .leading, spacing: SessionTheme.Spacing.xxs) {
                Text(title)
                    .font(SessionTheme.Typography.bodyMedium)
                    .foregroundStyle(SessionTheme.Colors.textPrimary)

                Text(subtitle)
                    .font(SessionTheme.Typography.small)
                    .foregroundStyle(SessionTheme.Colors.textTertiary)
            }

            content

            Spacer(minLength: 0)
        }
        .padding(SessionTheme.Spacing.lg)
        .frame(maxHeight: .infinity, alignment: .top)
        .background(
            RoundedRectangle(cornerRadius: SessionTheme.Radius.md)
                .fill(SessionTheme.Colors.bgCard)
        )
        .overlay(
            RoundedRectangle(cornerRadius: SessionTheme.Radius.md)
                .stroke(SessionTheme.Colors.border, lineWidth: 1)
        )
    }
}
