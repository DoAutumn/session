import SwiftUI

struct ConfigScreenHeader: View {
    let item: ConfigurationItem
    let dynamicCount: String?

    init(
        item: ConfigurationItem,
        dynamicCount: String? = nil
    ) {
        self.item = item
        self.dynamicCount = dynamicCount
    }

    var body: some View {
        VStack(alignment: .leading, spacing: SessionTheme.Spacing.sm) {
            HStack(spacing: SessionTheme.Spacing.md) {
                Image(systemName: item.icon)
                    .font(SessionTheme.Typography.headingSmall)
                    .foregroundStyle(item.iconColor)
                    .frame(width: 36, height: 36)
                    .background(
                        RoundedRectangle(cornerRadius: SessionTheme.Radius.md)
                            .fill(item.iconColor.opacity(0.15))
                    )

                VStack(alignment: .leading, spacing: SessionTheme.Spacing.xxs) {
                    Text(item.title)
                        .font(SessionTheme.Typography.heading)
                        .foregroundStyle(SessionTheme.Colors.textPrimary)

                    Text(dynamicCount ?? item.count)
                        .font(SessionTheme.Typography.tiny)
                        .foregroundStyle(SessionTheme.Colors.textTertiary)
                        .padding(.horizontal, SessionTheme.Spacing.sm)
                        .padding(.vertical, SessionTheme.Spacing.xxs)
                        .background(
                            Capsule().fill(SessionTheme.Colors.bgElevated)
                        )
                }

                Spacer()
            }

            Text(item.description)
                .font(SessionTheme.Typography.caption)
                .foregroundStyle(SessionTheme.Colors.textSecondary)
                .lineSpacing(SessionTheme.Spacing.xxs)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, SessionTheme.Spacing.xxxl)
        .padding(.vertical, SessionTheme.Spacing.xl)
        .overlay(alignment: .bottom) {
            Divider().opacity(0.3)
        }
    }
}
