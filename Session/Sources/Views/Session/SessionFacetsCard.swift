import MarkdownUI
import SwiftUI

struct SessionFacetsCard: View {
    let facets: SessionFacets

    @State
    private var isExpanded = true

    @Environment(\.accessibilityReduceMotion)
    private var reduceMotion

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            headerButton
            if isExpanded {
                expandedContent
            }
        }
        .background(
            RoundedRectangle(cornerRadius: SessionTheme.Radius.md)
                .fill(SessionTheme.Colors.bgCard)
        )
        .overlay(
            RoundedRectangle(cornerRadius: SessionTheme.Radius.md)
                .stroke(SessionTheme.Colors.border)
        )
        .clipShape(RoundedRectangle(cornerRadius: SessionTheme.Radius.md))
    }

    // MARK: - Header

    private var headerButton: some View {
        Button {
            withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.2)) {
                isExpanded.toggle()
            }
        } label: {
            HStack(spacing: SessionTheme.Spacing.sm) {
                Image(systemName: "sparkles")
                    .font(SessionTheme.Typography.small)
                    .symbolRenderingMode(.hierarchical)
                    .foregroundStyle(SessionTheme.Colors.purple)

                Text("AI Summary")
                    .font(SessionTheme.Typography.smallBold)
                    .foregroundStyle(SessionTheme.Colors.textSecondary)

                outcomeBadge

                helpfulnessBadge

                Spacer()

                sessionTypeBadge

                Image(systemName: "chevron.right")
                    .font(SessionTheme.Typography.nanoSemibold)
                    .foregroundStyle(SessionTheme.Colors.textTertiary)
                    .rotationEffect(.degrees(isExpanded ? 90 : 0))
            }
            .padding(.horizontal, SessionTheme.Spacing.lg)
            .padding(.vertical, SessionTheme.Spacing.md)
        }
        .buttonStyle(.plain)
    }

    // MARK: - Expanded Content

    private var expandedContent: some View {
        VStack(alignment: .leading, spacing: 0) {
            Divider().opacity(0.3)

            VStack(alignment: .leading, spacing: SessionTheme.Spacing.md) {
                // Brief Summary
                if !facets.briefSummary.isEmpty {
                    Markdown(facets.briefSummary)
                        .markdownTheme(.session)
                        .textSelection(.enabled)
                }

                // Goal
                if !facets.underlyingGoal.isEmpty {
                    goalSection
                }

                // Goal Categories
                if !facets.goalCategories.isEmpty {
                    goalCategoriesSection
                }

                // Friction
                if facets.totalFrictionCount > 0 {
                    frictionSection
                }
            }
            .padding(SessionTheme.Spacing.lg)
        }
    }

    // MARK: - Goal Section

    private var goalSection: some View {
        VStack(alignment: .leading, spacing: SessionTheme.Spacing.xs) {
            Label {
                Text("Goal")
                    .font(SessionTheme.Typography.microSemibold)
                    .foregroundStyle(SessionTheme.Colors.textTertiary)
            } icon: {
                Image(systemName: "target")
                    .font(SessionTheme.Typography.micro)
                    .foregroundStyle(SessionTheme.Colors.textTertiary)
            }

            Text(facets.underlyingGoal)
                .font(SessionTheme.Typography.caption)
                .foregroundStyle(SessionTheme.Colors.textPrimary)
                .textSelection(.enabled)
        }
    }

    // MARK: - Goal Categories

    private var goalCategoriesSection: some View {
        FlowLayout(spacing: SessionTheme.Spacing.xs) {
            ForEach(facets.sortedGoalCategories, id: \.name) { category in
                HStack(spacing: SessionTheme.Spacing.xxs) {
                    Text(SessionFacets.categoryLabel(category.name))
                        .font(SessionTheme.Typography.micro)
                        .foregroundStyle(SessionTheme.Colors.accent)

                    if category.count > 1 {
                        Text("\(category.count)")
                            .font(SessionTheme.Typography.micro)
                            .foregroundStyle(SessionTheme.Colors.accent.opacity(0.7))
                    }
                }
                .padding(.horizontal, SessionTheme.Spacing.sm)
                .padding(.vertical, SessionTheme.Spacing.xxs)
                .background(
                    RoundedRectangle(cornerRadius: SessionTheme.Radius.xs)
                        .fill(SessionTheme.Colors.accentDim)
                )
            }
        }
    }

    // MARK: - Friction Section

    private var frictionSection: some View {
        VStack(alignment: .leading, spacing: SessionTheme.Spacing.xs) {
            Label {
                Text("Friction")
                    .font(SessionTheme.Typography.microSemibold)
                    .foregroundStyle(SessionTheme.Colors.textTertiary)
            } icon: {
                Image(systemName: "exclamationmark.triangle")
                    .font(SessionTheme.Typography.micro)
                    .foregroundStyle(SessionTheme.Colors.orange)
            }

            FlowLayout(spacing: SessionTheme.Spacing.xs) {
                ForEach(facets.sortedFrictionItems, id: \.name) { item in
                    HStack(spacing: SessionTheme.Spacing.xxs) {
                        Text(SessionFacets.frictionLabel(item.name))
                            .font(SessionTheme.Typography.micro)
                            .foregroundStyle(SessionTheme.Colors.orange)

                        if item.count > 1 {
                            Text("\(item.count)")
                                .font(SessionTheme.Typography.micro)
                                .foregroundStyle(SessionTheme.Colors.orange.opacity(0.7))
                        }
                    }
                    .padding(.horizontal, SessionTheme.Spacing.sm)
                    .padding(.vertical, SessionTheme.Spacing.xxs)
                    .background(
                        RoundedRectangle(cornerRadius: SessionTheme.Radius.xs)
                            .fill(SessionTheme.Colors.orange.opacity(0.1))
                    )
                }
            }

            if !facets.frictionDetail.isEmpty {
                Text(facets.frictionDetail)
                    .font(SessionTheme.Typography.tiny)
                    .foregroundStyle(SessionTheme.Colors.textTertiary)
            }
        }
    }

    // MARK: - Badges

    private var outcomeBadge: some View {
        Text(facets.outcomeLabel)
            .font(SessionTheme.Typography.microSemibold)
            .foregroundStyle(outcomeColor)
            .padding(.horizontal, SessionTheme.Spacing.sm)
            .padding(.vertical, SessionTheme.Spacing.xxs)
            .background(
                RoundedRectangle(cornerRadius: SessionTheme.Radius.xs)
                    .fill(outcomeColor.opacity(0.1))
            )
    }

    private var helpfulnessBadge: some View {
        Text(facets.helpfulnessLabel)
            .font(SessionTheme.Typography.microSemibold)
            .foregroundStyle(helpfulnessColor)
            .padding(.horizontal, SessionTheme.Spacing.sm)
            .padding(.vertical, SessionTheme.Spacing.xxs)
            .background(
                RoundedRectangle(cornerRadius: SessionTheme.Radius.xs)
                    .fill(helpfulnessColor.opacity(0.1))
            )
    }

    private var sessionTypeBadge: some View {
        Text(facets.sessionTypeLabel)
            .font(SessionTheme.Typography.micro)
            .foregroundStyle(SessionTheme.Colors.textTertiary)
            .padding(.horizontal, SessionTheme.Spacing.sm)
            .padding(.vertical, SessionTheme.Spacing.xxs)
            .background(
                RoundedRectangle(cornerRadius: SessionTheme.Radius.xs)
                    .fill(SessionTheme.Colors.bgElevated)
            )
    }

    // MARK: - Colors

    private var outcomeColor: Color {
        switch facets.outcome {
        case "success": SessionTheme.Colors.green
        case "partially_achieved": SessionTheme.Colors.orange
        case "failure": SessionTheme.Colors.red
        default: SessionTheme.Colors.textTertiary
        }
    }

    private var helpfulnessColor: Color {
        switch facets.claudeHelpfulness {
        case "very_helpful": SessionTheme.Colors.green
        case "slightly_helpful": SessionTheme.Colors.accent
        case "not_helpful": SessionTheme.Colors.orange
        case "harmful": SessionTheme.Colors.red
        default: SessionTheme.Colors.textTertiary
        }
    }
}

// MARK: - Flow Layout

/// A simple horizontal wrapping layout for tag chips.
struct FlowLayout: Layout {
    let spacing: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache _: inout ()) -> CGSize {
        let result = computeLayout(proposal: proposal, subviews: subviews)
        return result.size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache _: inout ()) {
        let result = computeLayout(proposal: proposal, subviews: subviews)
        for (index, offset) in result.offsets.enumerated() {
            subviews[index].place(
                at: CGPoint(x: bounds.minX + offset.x, y: bounds.minY + offset.y),
                proposal: .unspecified
            )
        }
    }

    private struct LayoutResult {
        let size: CGSize
        let offsets: [CGPoint]
    }

    private func computeLayout(proposal: ProposedViewSize, subviews: Subviews) -> LayoutResult {
        let maxWidth = proposal.width ?? .infinity
        var offsets: [CGPoint] = []
        var currentX: CGFloat = 0
        var currentY: CGFloat = 0
        var lineHeight: CGFloat = 0
        var totalHeight: CGFloat = 0
        var totalWidth: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if currentX + size.width > maxWidth, currentX > 0 {
                currentX = 0
                currentY += lineHeight + spacing
                lineHeight = 0
            }
            offsets.append(CGPoint(x: currentX, y: currentY))
            lineHeight = max(lineHeight, size.height)
            currentX += size.width + spacing
            totalWidth = max(totalWidth, currentX - spacing)
            totalHeight = currentY + lineHeight
        }

        return LayoutResult(
            size: CGSize(width: totalWidth, height: totalHeight),
            offsets: offsets
        )
    }
}
