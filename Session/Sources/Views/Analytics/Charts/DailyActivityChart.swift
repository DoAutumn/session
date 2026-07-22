import Charts
import SwiftUI

struct DailyActivityChart: View {
    let dailyActivity: [StatsCache.DailyActivity]
    @Binding
    var selectedDate: Date?

    var body: some View {
        ChartCard(title: "Daily Activity", subtitle: "Messages and sessions over time") {
            Chart {
                ForEach(dailyActivity) { day in
                    BarMark(
                        x: .value("Date", AnalyticsFormatters.parseDate(day.date)),
                        y: .value("Messages", day.messageCount)
                    )
                    .foregroundStyle(SessionTheme.Colors.accent.opacity(0.8))
                    .cornerRadius(2)
                }

                if let selectedDate {
                    RuleMark(x: .value("Selected", selectedDate))
                        .foregroundStyle(SessionTheme.Colors.textTertiary.opacity(0.5))
                        .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 4]))
                }
            }
            .chartXSelection(value: $selectedDate)
            .chartXAxis {
                AxisMarks(values: .stride(by: .day, count: max(dailyActivity.count / 8, 7))) { _ in
                    AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5, dash: [3, 3]))
                        .foregroundStyle(SessionTheme.Colors.border)
                    AxisValueLabel(format: .dateTime.month(.abbreviated).day())
                        .foregroundStyle(SessionTheme.Colors.textTertiary)
                        .font(SessionTheme.Typography.micro)
                }
            }
            .chartYAxis {
                AxisMarks { _ in
                    AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5, dash: [3, 3]))
                        .foregroundStyle(SessionTheme.Colors.border)
                    AxisValueLabel()
                        .foregroundStyle(SessionTheme.Colors.textTertiary)
                        .font(SessionTheme.Typography.micro)
                }
            }
            .chartPlotStyle { plotArea in
                plotArea.background(SessionTheme.Colors.bgCard.opacity(0.3))
            }
            .frame(height: 220)
            .chartOverlay { proxy in
                GeometryReader { geometry in
                    if let selectedDate,
                       let entry = entryForDate(selectedDate),
                       let xPos = proxy.position(forX: selectedDate) {
                        let clampedX = min(max(xPos, 80), geometry.size.width - 80)

                        annotationView(for: entry)
                            .position(x: clampedX, y: 12)
                    }
                }
                .allowsHitTesting(false)
            }
        }
    }

    private func entryForDate(_ date: Date) -> StatsCache.DailyActivity? {
        dailyActivity.first {
            Calendar.current.isDate(AnalyticsFormatters.parseDate($0.date), inSameDayAs: date)
        }
    }

    private func annotationView(for entry: StatsCache.DailyActivity) -> some View {
        VStack(spacing: SessionTheme.Spacing.xxs) {
            Text(AnalyticsFormatters.formatLocalizedDate(entry.date))
                .font(SessionTheme.Typography.micro)
                .foregroundStyle(SessionTheme.Colors.textTertiary)
            Text("\(entry.messageCount) msgs · \(entry.sessionCount) sessions")
                .font(SessionTheme.Typography.microMedium)
                .foregroundStyle(SessionTheme.Colors.textPrimary)
        }
        .padding(SessionTheme.Spacing.xs)
        .background(
            RoundedRectangle(cornerRadius: SessionTheme.Radius.xs)
                .fill(SessionTheme.Colors.bgElevated)
                .shadow(color: .black.opacity(0.2), radius: 4, y: 2)
        )
    }
}
