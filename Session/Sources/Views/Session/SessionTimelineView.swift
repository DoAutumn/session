import Charts
import SwiftUI

struct SessionTimelineView: View {
    let group: SessionGroup

    @Environment(AppState.self)
    private var appState

    @State
    private var hoveredEntry: TimelineEntry?

    private var entries: [TimelineEntry] {
        var result: [TimelineEntry] = []
        let now = Date()

        result.append(TimelineEntry(
            id: group.parent.id,
            label: group.parent.title,
            startDate: group.parent.startedAt,
            endDate: group.parent.endedAt ?? now,
            isParent: true,
            agentType: nil,
            session: group.parent
        ))

        for agent in group.agents {
            let label = agent.agentDescription
                ?? agent.agentType
                ?? agent.title
            result.append(TimelineEntry(
                id: agent.id,
                label: label,
                startDate: agent.startedAt,
                endDate: agent.endedAt ?? now,
                isParent: false,
                agentType: agent.agentType,
                session: agent
            ))
        }

        return result
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            header
            Divider().opacity(0.3)
            ScrollView {
                ganttChart
                    .padding(SessionTheme.Spacing.lg)
                legend
                    .padding(.horizontal, SessionTheme.Spacing.lg)
                    .padding(.bottom, SessionTheme.Spacing.lg)
            }
        }
        .background(SessionTheme.Colors.bgApp)
    }

    // MARK: - Header

    private var header: some View {
        HStack {
            Label("Session Timeline", systemImage: "chart.bar.xaxis")
                .font(SessionTheme.Typography.bodyMedium)
                .foregroundStyle(SessionTheme.Colors.textPrimary)

            Spacer()

            Text("\(group.agentCount) agents")
                .font(SessionTheme.Typography.tiny)
                .foregroundStyle(SessionTheme.Colors.purple)
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(
                    Capsule().fill(SessionTheme.Colors.purple.opacity(0.15))
                )
        }
        .padding(.horizontal, SessionTheme.Spacing.lg)
        .padding(.vertical, SessionTheme.Spacing.md)
    }

    // MARK: - Gantt Chart

    private var ganttChart: some View {
        Chart(entries) { entry in
            BarMark(
                xStart: .value("Start", entry.startDate),
                xEnd: .value("End", entry.endDate),
                y: .value("Session", entry.label)
            )
            .foregroundStyle(colorForEntry(entry))
            .cornerRadius(3)
            .opacity(hoveredEntry?.id == entry.id ? 1.0 : 0.85)
        }
        .chartXAxis {
            AxisMarks { _ in
                AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5, dash: [3, 3]))
                    .foregroundStyle(SessionTheme.Colors.border)
                AxisValueLabel(format: .dateTime.hour().minute().second())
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
                    .font(SessionTheme.Typography.tiny)
            }
        }
        .chartPlotStyle { plotArea in
            plotArea.background(SessionTheme.Colors.bgCard.opacity(0.3))
        }
        .chartOverlay { proxy in
            GeometryReader { geometry in
                Rectangle()
                    .fill(.clear)
                    .contentShape(Rectangle())
                    .onTapGesture { location in
                        guard let date: Date = proxy.value(atX: location.x) else { return }
                        if let tapped = entries.first(where: {
                            date >= $0.startDate && date <= $0.endDate
                        }) {
                            appState.selectedSession = tapped.session
                        }
                    }
            }
        }
        .frame(height: CGFloat(max(entries.count * 36, 120)))
        .padding(SessionTheme.Spacing.lg)
        .background(
            RoundedRectangle(cornerRadius: SessionTheme.Radius.md)
                .fill(SessionTheme.Colors.bgCard)
        )
        .overlay(
            RoundedRectangle(cornerRadius: SessionTheme.Radius.md)
                .stroke(SessionTheme.Colors.border, lineWidth: 1)
        )
    }

    // MARK: - Legend

    private var legend: some View {
        HStack(spacing: SessionTheme.Spacing.md) {
            legendItem(color: SessionTheme.Colors.accent, label: "Parent")
            legendItem(color: SessionTheme.Colors.blue, label: "Explore")
            legendItem(color: SessionTheme.Colors.green, label: "Plan")
            legendItem(color: SessionTheme.Colors.purple, label: "Other")
        }
        .font(SessionTheme.Typography.tiny)
        .foregroundStyle(SessionTheme.Colors.textTertiary)
    }

    private func legendItem(color: Color, label: String) -> some View {
        HStack(spacing: 4) {
            Circle()
                .fill(color)
                .frame(width: 8, height: 8)
            Text(label)
        }
    }

    // MARK: - Helpers

    private func colorForEntry(_ entry: TimelineEntry) -> Color {
        if entry.isParent { return SessionTheme.Colors.accent }
        switch entry.agentType?.lowercased() {
        case "explore": return SessionTheme.Colors.blue
        case "plan": return SessionTheme.Colors.green
        default: return SessionTheme.Colors.purple
        }
    }
}

// MARK: - Timeline Entry

struct TimelineEntry: Identifiable {
    let id: String
    let label: String
    let startDate: Date
    let endDate: Date
    let isParent: Bool
    let agentType: String?
    let session: Session
}
