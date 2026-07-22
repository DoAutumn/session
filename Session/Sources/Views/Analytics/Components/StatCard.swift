import SwiftUI

struct StatCard: View {
    let title: String
    let value: String
    var subtitle: String?
    let icon: String
    let color: Color
    var dimmed: Bool = false
    var info: String?

    var body: some View {
        VStack(alignment: .leading, spacing: SessionTheme.Spacing.sm) {
            HStack {
                Image(systemName: icon)
                    .font(.system(size: 14))
                    .foregroundStyle(color)

                Spacer()

                if let info {
                    InfoTooltipButton(text: info)
                }
            }

            VStack(alignment: .leading, spacing: SessionTheme.Spacing.xxs) {
                Text(value)
                    .font(SessionTheme.Typography.heading)
                    .foregroundStyle(dimmed ? SessionTheme.Colors.textTertiary : SessionTheme.Colors.textPrimary)

                Text(title)
                    .font(SessionTheme.Typography.small)
                    .foregroundStyle(SessionTheme.Colors.textSecondary)

                Group {
                    if let subtitle {
                        Text(subtitle)
                    } else {
                        Text(" ")
                    }
                }
                .font(SessionTheme.Typography.micro)
                .foregroundStyle(SessionTheme.Colors.textTertiary)
            }
        }
        .padding(SessionTheme.Spacing.md)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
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

// MARK: - Info Tooltip Button

private struct InfoTooltipButton: View {
    let text: String

    @State
    private var isPresented = false

    var body: some View {
        Button {
            isPresented.toggle()
        } label: {
            Image(systemName: "info.circle")
                .font(.system(size: 12))
                .foregroundStyle(SessionTheme.Colors.textTertiary)
        }
        .buttonStyle(.plain)
        .popover(isPresented: $isPresented, arrowEdge: .top) {
            Text(text)
                .font(SessionTheme.Typography.small)
                .foregroundStyle(SessionTheme.Colors.textSecondary)
                .padding(SessionTheme.Spacing.md)
                .frame(maxWidth: 260)
        }
    }
}
