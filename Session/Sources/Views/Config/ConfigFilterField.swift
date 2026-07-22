import SwiftUI

struct ConfigFilterField: View {
    @Binding
    var searchQuery: String
    var placeholder: String = "Filter\u{2026}"

    var body: some View {
        HStack(spacing: SessionTheme.Spacing.sm) {
            Image(systemName: "magnifyingglass")
                .font(SessionTheme.Typography.caption)
                .foregroundStyle(SessionTheme.Colors.textTertiary)

            TextField(placeholder, text: $searchQuery)
                .textFieldStyle(.plain)
                .font(SessionTheme.Typography.caption)
                .foregroundStyle(SessionTheme.Colors.textPrimary)

            if !searchQuery.isEmpty {
                Button {
                    searchQuery = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(SessionTheme.Typography.caption)
                        .foregroundStyle(SessionTheme.Colors.textTertiary)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, SessionTheme.Spacing.md)
        .padding(.vertical, SessionTheme.Spacing.sm)
    }
}
