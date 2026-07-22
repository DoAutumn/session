import Charts
import SwiftUI

struct CostBreakdownView: View {
    let entries: [CostBreakdownEntry]
    let totalCost: Double

    private var hasCostData: Bool {
        totalCost > 0
    }

    var body: some View {
        ChartCard(title: "Cost & Token Breakdown", subtitle: "Per-model cost and token distribution") {
            if hasCostData {
                costAndTokenLayout
            } else {
                tokenOnlyLayout
            }
        }
    }

    // MARK: - Layout with cost data (API users)

    private var costAndTokenLayout: some View {
        HStack(alignment: .top, spacing: SessionTheme.Spacing.xxl) {
            costDonut
                .frame(maxWidth: .infinity)
            tokenTable
                .frame(maxWidth: .infinity)
        }
        .frame(height: 280)
    }

    // MARK: - Layout without cost data (subscription users)

    private var tokenOnlyLayout: some View {
        VStack(alignment: .leading, spacing: SessionTheme.Spacing.md) {
            HStack(spacing: SessionTheme.Spacing.sm) {
                Image(systemName: "info.circle")
                    .font(.system(size: 12))
                    .foregroundStyle(SessionTheme.Colors.textTertiary)
                Text("Cost tracking is available for API users only")
                    .font(SessionTheme.Typography.micro)
                    .foregroundStyle(SessionTheme.Colors.textTertiary)
            }
            tokenTable
        }
    }

    // MARK: - Cost Donut

    private var costDonut: some View {
        VStack(spacing: SessionTheme.Spacing.sm) {
            Chart(entries) { entry in
                SectorMark(
                    angle: .value("Cost", entry.cost),
                    innerRadius: .ratio(0.6),
                    angularInset: 2
                )
                .foregroundStyle(by: .value("Model", entry.model))
                .cornerRadius(4)
            }
            .chartForegroundStyleScale(
                domain: entries.map(\.model),
                range: AnalyticsColorPalette.colors(count: entries.count)
            )
            .chartBackground { _ in
                VStack(spacing: SessionTheme.Spacing.xxs) {
                    Text("Total")
                        .font(SessionTheme.Typography.micro)
                        .foregroundStyle(SessionTheme.Colors.textTertiary)
                    Text(AnalyticsFormatters.formatCost(totalCost))
                        .font(SessionTheme.Typography.heading)
                        .foregroundStyle(SessionTheme.Colors.textPrimary)
                }
            }
            .chartLegend(.hidden)
            .frame(height: 180)

            // Legend
            HStack(spacing: SessionTheme.Spacing.md) {
                ForEach(Array(entries.enumerated()), id: \.element.id) { index, entry in
                    HStack(spacing: SessionTheme.Spacing.xs) {
                        Circle()
                            .fill(AnalyticsColorPalette.colors(count: entries.count)[index])
                            .frame(width: 8, height: 8)
                        Text("\(entry.model) \(AnalyticsFormatters.formatCost(entry.cost))")
                            .font(SessionTheme.Typography.micro)
                            .foregroundStyle(SessionTheme.Colors.textSecondary)
                    }
                }
            }
        }
    }

    // MARK: - Token Table

    private var tokenTable: some View {
        VStack(alignment: .leading, spacing: SessionTheme.Spacing.xs) {
            // Header
            HStack {
                Text("Model")
                    .frame(maxWidth: .infinity, alignment: .leading)
                Text("Input")
                    .frame(width: 70, alignment: .trailing)
                Text("Output")
                    .frame(width: 70, alignment: .trailing)
                Text("Cache")
                    .frame(width: 70, alignment: .trailing)
            }
            .font(SessionTheme.Typography.microSemibold)
            .foregroundStyle(SessionTheme.Colors.textTertiary)

            Divider()
                .background(SessionTheme.Colors.border)

            ForEach(entries) { entry in
                HStack {
                    Text(entry.model)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Text(AnalyticsFormatters.formatLargeNumber(entry.inputTokens))
                        .frame(width: 70, alignment: .trailing)
                    Text(AnalyticsFormatters.formatLargeNumber(entry.outputTokens))
                        .frame(width: 70, alignment: .trailing)
                    Text(AnalyticsFormatters.formatLargeNumber(entry.cacheTokens))
                        .frame(width: 70, alignment: .trailing)
                }
                .font(SessionTheme.Typography.micro)
                .foregroundStyle(SessionTheme.Colors.textSecondary)
            }
        }
        .padding(.top, SessionTheme.Spacing.sm)
    }
}
