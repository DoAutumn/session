import Charts
import SwiftUI

struct AnalyticsDashboardView: View {
    var projects: [Project] = []
    var providerKind: ProviderKind = .claudeCode
    @State
    private var viewModel: AnalyticsViewModel
    @State
    private var loadBounce = 0

    // Interactive chart selections
    @State
    private var dailySelectedDate: Date?
    @State
    private var tokenSelectedDate: Date?
    @State
    private var toolCallSelectedDate: Date?
    @State
    private var modelSelectedAngle: Int?

    init(
        projects: [Project] = [],
        providerKind: ProviderKind = .claudeCode,
        viewModel: AnalyticsViewModel = AnalyticsViewModel()
    ) {
        self.projects = projects
        self.providerKind = providerKind
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        Group {
            if viewModel.isLoading {
                AnalyticsShimmerView()
                    .transition(.opacity)
            } else if let stats = viewModel.stats {
                dashboardContent(stats)
                    .transition(.opacity)
            } else {
                emptyState
                    .transition(.opacity)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(SessionTheme.Colors.bgApp)
        .animation(.easeInOut(duration: 0.35), value: viewModel.isLoading)
        .animation(.easeInOut(duration: 0.3), value: viewModel.selectedDateRange)
        .toolbar {
            analyticsToolbar
        }
        .task(id: providerKind) {
            await viewModel.loadStats(
                projects: projects,
                providerKind: providerKind
            )
        }
    }

    // MARK: - Toolbar

    @ToolbarContentBuilder
    private var analyticsToolbar: some ToolbarContent { // swiftlint:disable:this attributes
        ToolbarItemGroup(placement: .principal) {
            Spacer()
        }
        ToolbarItemGroup(placement: .primaryAction) {
            dateRangePicker
            customRangeButton
            exportMenu
            refreshButton
        }
    }

    private var dateRangePicker: some View {
        Picker("Range", selection: Binding(
            get: {
                if viewModel.isCustomRange { return "Custom" }
                return viewModel.selectedDateRange.id
            },
            set: { newValue in
                switch newValue {
                case "7d": viewModel.selectedDateRange = .week
                case "30d": viewModel.selectedDateRange = .month
                case "90d": viewModel.selectedDateRange = .quarter
                case "All": viewModel.selectedDateRange = .all
                default: break
                }
            }
        )) {
            ForEach(AnalyticsDateRange.presets) { range in
                Text(range.label).tag(range.id)
            }
        }
        .pickerStyle(.segmented)
        .frame(width: 200)
    }

    private var customRangeButton: some View {
        Button {
            viewModel.isCustomRangePresented.toggle()
        } label: {
            Image(systemName: viewModel.isCustomRange ? "calendar.circle.fill" : "calendar")
                .foregroundStyle(viewModel.isCustomRange ? SessionTheme.Colors.accent : SessionTheme.Colors.textTertiary)
                .contentTransition(.symbolEffect(.replace))
        }
        .help("Custom date range")
        .popover(isPresented: $viewModel.isCustomRangePresented, arrowEdge: .bottom) {
            customRangePopover
        }
    }

    private var customRangePopover: some View {
        VStack(spacing: SessionTheme.Spacing.md) {
            Text("Custom Range")
                .font(SessionTheme.Typography.bodyMedium)
                .foregroundStyle(SessionTheme.Colors.textPrimary)

            DatePicker("From", selection: $viewModel.customStartDate, displayedComponents: .date)
                .datePickerStyle(.field)
            DatePicker("To", selection: $viewModel.customEndDate, displayedComponents: .date)
                .datePickerStyle(.field)

            HStack {
                Button("Cancel") {
                    viewModel.isCustomRangePresented = false
                }
                .buttonStyle(.plain)
                .foregroundStyle(SessionTheme.Colors.textSecondary)

                Spacer()

                Button("Apply") {
                    viewModel.applyCustomRange()
                }
                .buttonStyle(.borderedProminent)
                .tint(SessionTheme.Colors.accent)
            }
        }
        .padding(SessionTheme.Spacing.lg)
        .frame(width: 260)
    }

    private var exportMenu: some View {
        Menu {
            if let stats = viewModel.stats {
                Section("Share") {
                    Button {
                        shareAsImage(stats)
                    } label: {
                        Label("Share as Image", systemImage: "photo")
                    }
                }
                Section("Export CSV") {
                    ForEach(AnalyticsExportType.allCases) { type in
                        Button(type.rawValue) {
                            let csv = AnalyticsCSVExporter.export(stats, type: type)
                            AnalyticsCSVExporter.presentSavePanel(csv: csv, suggestedName: type.suggestedFileName)
                        }
                    }
                }
            }
        } label: {
            Image(systemName: "square.and.arrow.up")
                .foregroundStyle(SessionTheme.Colors.textTertiary)
        }
        .menuStyle(.borderlessButton)
        .menuIndicator(.hidden)
        .frame(width: 24)
        .disabled(viewModel.stats == nil)
    }

    private func shareAsImage(_ stats: StatsCache) {
        let snapshotContent = AnalyticsSnapshotView(
            stats: stats,
            viewModel: viewModel
        )
        guard let image = AnalyticsImageExporter.renderToImage(snapshotContent) else { return }
        AnalyticsImageExporter.presentSavePanel(image: image)
    }

    private var refreshButton: some View {
        Button {
            Task {
                await viewModel.loadStats(
                    projects: projects,
                    providerKind: providerKind
                )
            }
        } label: {
            Image(systemName: "arrow.clockwise")
                .foregroundStyle(SessionTheme.Colors.textTertiary)
                .rotateSymbolEffect(value: viewModel.isLoading)
        }
        .disabled(viewModel.isLoading)
        .help("Refresh analytics")
    }

    // MARK: - Empty State

    private var emptyState: some View {
        VStack(spacing: SessionTheme.Spacing.md) {
            Image(systemName: "chart.xyaxis.line")
                .font(.system(size: 48))
                .foregroundStyle(SessionTheme.Colors.textTertiary)
                .symbolEffect(.bounce, value: loadBounce)

            Text("No Analytics Data")
                .font(SessionTheme.Typography.heading)
                .foregroundStyle(SessionTheme.Colors.textPrimary)

            Text(
                providerKind == .cursor
                    ? "No session analytics yet — open some Cursor chats first"
                    : "Stats cache not found at ~/.claude/stats-cache.json"
            )
                .font(SessionTheme.Typography.caption)
                .foregroundStyle(SessionTheme.Colors.textSecondary)
        }
        .onAppear { loadBounce += 1 }
    }

    // MARK: - Dashboard Content

    private func dashboardContent(_ stats: StatsCache) -> some View {
        VStack(spacing: 0) {
            header(stats)
            ScrollView {
                VStack(alignment: .leading, spacing: SessionTheme.Spacing.xxl) {
                    summaryCards(stats)

                    DailyActivityChart(
                        dailyActivity: viewModel.filteredDailyActivity,
                        selectedDate: $dailySelectedDate
                    )

                    HourlyActivityChart(hourCounts: stats.sortedHourCounts)

                    ContributionHeatmap(entries: viewModel.heatmapData)

                    TokenUsageOverTimeChart(
                        data: viewModel.tokenTimeSeriesData,
                        selectedDate: $tokenSelectedDate
                    )

                    ToolCallsOverTimeChart(
                        dailyActivity: viewModel.filteredDailyActivity,
                        selectedDate: $toolCallSelectedDate
                    )

                    HStack(alignment: .top, spacing: SessionTheme.Spacing.lg) {
                        ModelUsageChart(
                            modelUsage: stats.modelUsage,
                            selectedAngle: $modelSelectedAngle
                        )
                        .frame(maxHeight: .infinity)

                        CostBreakdownView(
                            entries: viewModel.costBreakdownEntries,
                            totalCost: viewModel.totalCost
                        )
                        .frame(maxHeight: .infinity)
                    }
                    .fixedSize(horizontal: false, vertical: true)
                }
                .padding(SessionTheme.Spacing.xxl)
            }
        }
    }

    // MARK: - Header

    private func header(_ stats: StatsCache) -> some View {
        VStack(alignment: .leading, spacing: SessionTheme.Spacing.sm) {
            HStack(spacing: SessionTheme.Spacing.md) {
                Image(systemName: "chart.xyaxis.line")
                    .font(SessionTheme.Typography.headingSmall)
                    .foregroundStyle(SessionTheme.Colors.accent)
                    .frame(width: 36, height: 36)
                    .background(
                        RoundedRectangle(cornerRadius: SessionTheme.Radius.md)
                            .fill(SessionTheme.Colors.accent.opacity(0.15))
                    )

                VStack(alignment: .leading, spacing: SessionTheme.Spacing.xxs) {
                    Text("Session Analytics")
                        .font(SessionTheme.Typography.heading)
                        .foregroundStyle(SessionTheme.Colors.textPrimary)

                    HStack(spacing: SessionTheme.Spacing.xs) {
                        Text("Last computed: \(AnalyticsFormatters.formatLocalizedDate(stats.lastComputedDate))")
                            .font(SessionTheme.Typography.tiny)
                            .foregroundStyle(SessionTheme.Colors.textTertiary)
                            .padding(.horizontal, SessionTheme.Spacing.sm)
                            .padding(.vertical, SessionTheme.Spacing.xxs)
                            .background(
                                Capsule().fill(SessionTheme.Colors.bgElevated)
                            )

                        if case let .custom(start, end) = viewModel.selectedDateRange {
                            Text(
                                "\(AnalyticsFormatters.formatShortDate(start)) — \(AnalyticsFormatters.formatShortDate(end))"
                            )
                            .font(SessionTheme.Typography.tiny)
                            .foregroundStyle(SessionTheme.Colors.accent)
                            .padding(.horizontal, SessionTheme.Spacing.sm)
                            .padding(.vertical, SessionTheme.Spacing.xxs)
                            .background(
                                Capsule().fill(SessionTheme.Colors.accentDim)
                            )
                        }
                    }
                }

                Spacer()
            }

            Text(
                providerKind == .cursor
                    ? "Usage aggregated from Cursor agent transcripts under ~/.cursor/projects"
                    : "Claude Code usage statistics from ~/.claude/stats-cache.json"
            )
                .font(SessionTheme.Typography.caption)
                .foregroundStyle(SessionTheme.Colors.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, SessionTheme.Spacing.xxxl)
        .padding(.vertical, SessionTheme.Spacing.xl)
        .overlay(alignment: .bottom) {
            Divider().opacity(0.3)
        }
    }

    // MARK: - Summary Cards

    private let cardColumns = Array(repeating: GridItem(.flexible(), spacing: SessionTheme.Spacing.md), count: 4)
    private let cardRowHeight: CGFloat = 110

    private func summaryCards(_ stats: StatsCache) -> some View {
        LazyVGrid(columns: cardColumns, spacing: SessionTheme.Spacing.md) {
            StatCard(
                title: "Total Sessions",
                value: "\(stats.totalSessions)",
                icon: "rectangle.stack.fill",
                color: SessionTheme.Colors.accent
            )
            .frame(height: cardRowHeight)

            StatCard(
                title: "Total Messages",
                value: AnalyticsFormatters.formatLargeNumber(stats.totalMessages),
                icon: "message.fill",
                color: SessionTheme.Colors.blue
            )
            .frame(height: cardRowHeight)

            StatCard(
                title: "Longest Session",
                value: stats.longestSessionFormatted,
                subtitle: "\(stats.longestSession.messageCount) messages",
                icon: "timer",
                color: SessionTheme.Colors.orange
            )
            .frame(height: cardRowHeight)

            StatCard(
                title: "First Session",
                value: AnalyticsFormatters.formatFirstSessionDate(stats.firstSessionParsedDate),
                icon: "calendar",
                color: SessionTheme.Colors.green
            )
            .frame(height: cardRowHeight)

            // Row 2
            StatCard(
                title: "Total Cost",
                value: viewModel.hasCostData ? AnalyticsFormatters.formatCost(viewModel.totalCost) : "—",
                subtitle: viewModel.hasCostData ? nil : "included in subscription",
                icon: "dollarsign.circle.fill",
                color: SessionTheme.Colors.green,
                dimmed: !viewModel.hasCostData,
                info: viewModel
                    .hasCostData ? nil :
                    // swiftlint:disable:next line_length
                    "API users see per-model costs here. Subscription plans (Max, Pro) include usage at no extra charge."
            )
            .frame(height: cardRowHeight)

            StatCard(
                title: "Total Tokens",
                value: AnalyticsFormatters.formatLargeNumber(viewModel.totalTokens),
                icon: "number.circle.fill",
                color: SessionTheme.Colors.purple
            )
            .frame(height: cardRowHeight)

            StatCard(
                title: "Tool Calls",
                value: AnalyticsFormatters.formatLargeNumber(viewModel.totalToolCalls),
                icon: "wrench.and.screwdriver.fill",
                color: SessionTheme.Colors.teal
            )
            .frame(height: cardRowHeight)

            StatCard(
                title: "Time Saved",
                value: viewModel.timeSavedFormatted,
                subtitle: viewModel.hasTimeSavedData ? "speculation cache" : "no cache data",
                icon: "clock.arrow.2.circlepath",
                color: SessionTheme.Colors.blue,
                dimmed: !viewModel.hasTimeSavedData
            )
            .frame(height: cardRowHeight)
        }
    }
}
