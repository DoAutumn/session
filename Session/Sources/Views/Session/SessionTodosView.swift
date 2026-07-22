import SwiftUI

struct SessionTodosView: View {
    let todos: [SessionTodo]

    @State
    private var isExpanded = true

    @Environment(\.accessibilityReduceMotion)
    private var reduceMotion

    private var completedCount: Int { todos.filter { $0.status == .completed }.count }
    private var inProgressCount: Int { todos.filter { $0.status == .inProgress }.count }
    private var pendingCount: Int { todos.filter { $0.status == .pending }.count }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            headerButton
            if isExpanded {
                todosList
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
                Image(systemName: "checklist")
                    .font(SessionTheme.Typography.small)
                    .symbolRenderingMode(.hierarchical)
                    .foregroundStyle(SessionTheme.Colors.accent)

                Text("Todos")
                    .font(SessionTheme.Typography.smallBold)
                    .foregroundStyle(SessionTheme.Colors.textSecondary)

                statusSummary

                Spacer()

                Text("\(todos.count)")
                    .font(SessionTheme.Typography.microSemibold)
                    .foregroundStyle(SessionTheme.Colors.accent)
                    .padding(.horizontal, SessionTheme.Spacing.sm)
                    .padding(.vertical, SessionTheme.Spacing.xxs)
                    .background(
                        RoundedRectangle(cornerRadius: SessionTheme.Radius.xs)
                            .fill(SessionTheme.Colors.accentDim)
                    )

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

    // MARK: - Status Summary

    private var statusSummary: some View {
        HStack(spacing: SessionTheme.Spacing.xs) {
            if completedCount > 0 {
                statusPill(count: completedCount, color: SessionTheme.Colors.green)
            }
            if inProgressCount > 0 {
                statusPill(count: inProgressCount, color: SessionTheme.Colors.accent)
            }
            if pendingCount > 0 {
                statusPill(count: pendingCount, color: SessionTheme.Colors.textTertiary)
            }
        }
    }

    private func statusPill(count: Int, color: Color) -> some View {
        Text("\(count)")
            .font(SessionTheme.Typography.micro)
            .foregroundStyle(color)
            .padding(.horizontal, SessionTheme.Spacing.xs)
            .padding(.vertical, 1)
            .background(
                RoundedRectangle(cornerRadius: SessionTheme.Radius.xs)
                    .fill(color.opacity(0.1))
            )
    }

    // MARK: - Todos List

    private var todosList: some View {
        VStack(alignment: .leading, spacing: 0) {
            Divider().opacity(0.3)

            ForEach(Array(todos.enumerated()), id: \.element.id) { index, todo in
                todoRow(todo)
                if index < todos.count - 1 {
                    Divider()
                        .opacity(0.15)
                        .padding(.leading, SessionTheme.Spacing.xxxl)
                }
            }
        }
    }

    private func todoRow(_ todo: SessionTodo) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: SessionTheme.Spacing.md) {
            statusIcon(for: todo.status)

            VStack(alignment: .leading, spacing: SessionTheme.Spacing.xxs) {
                Text(todo.content)
                    .font(SessionTheme.Typography.caption)
                    .foregroundStyle(
                        todo.status == .completed
                            ? SessionTheme.Colors.textTertiary
                            : SessionTheme.Colors.textPrimary
                    )
                    .strikethrough(todo.status == .completed, color: SessionTheme.Colors.textTertiary)

                if todo.status == .inProgress {
                    Text(todo.activeForm)
                        .font(SessionTheme.Typography.tiny)
                        .foregroundStyle(SessionTheme.Colors.accent)
                }
            }

            Spacer()
        }
        .padding(.horizontal, SessionTheme.Spacing.lg)
        .padding(.vertical, SessionTheme.Spacing.sm)
    }

    private func statusIcon(for status: SessionTodo.Status) -> some View {
        Group {
            switch status {
            case .completed:
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(SessionTheme.Colors.green)
                    .symbolEffect(.bounce, value: status)
            case .inProgress:
                Image(systemName: "circle.dotted")
                    .foregroundStyle(SessionTheme.Colors.accent)
                    .breatheSymbolEffect(isActive: !reduceMotion)
            case .pending:
                Image(systemName: "circle")
                    .foregroundStyle(SessionTheme.Colors.textTertiary)
            }
        }
        .font(SessionTheme.Typography.caption)
    }
}
