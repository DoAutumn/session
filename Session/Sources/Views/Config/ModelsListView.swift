import SwiftUI

struct ModelsListView: View {
    let item: ConfigurationItem
    @Environment(\.provider)
    private var provider
    @Environment(AppState.self)
    private var appState
    @State
    private var isRevealed = false
    @State
    private var currentDefault: String?
    @State
    private var projectModel: String?
    @State
    private var filterQuery = ""

    private var filteredModels: [String] {
        let q = filterQuery.trimmingCharacters(in: .whitespaces)
        guard !q.isEmpty else { return provider.supportedModels }
        return provider.supportedModels
            .compactMap { model -> (String, Int)? in
                guard let m = HighlightedText.fuzzyMatch(model, query: q) else { return nil }
                return (model, m.score)
            }
            .sorted { $0.1 > $1.1 }
            .map(\.0)
    }

    var body: some View {
        VStack(spacing: 0) {
            ConfigScreenHeader(
                item: item,
                dynamicCount: "\(provider.supportedModels.count) \(provider.supportedModels.count == 1 ? "model" : "models")"
            )

            if filteredModels.isEmpty, !filterQuery.isEmpty {
                ConfigEmptyState(
                    icon: "magnifyingglass",
                    message: "No models match \"\(filterQuery)\"",
                    hint: "Try a different search term"
                )
            } else {
                configContent
            }
        }
        .background(SessionTheme.Colors.bgApp)
        .toolbar {
            ConfigLayoutToolbar(screenID: item.id, filterQuery: $filterQuery, placeholder: "Find in Models\u{2026}")
        }
        .task {
            currentDefault = provider.defaultModelName
            loadProjectModel()
            isRevealed = false
            try? await Task.sleep(for: .milliseconds(50))
            withAnimation(.easeOut(duration: 0.4)) {
                isRevealed = true
            }
        }
        .onChange(of: appState.configProjectPath) {
            loadProjectModel()
        }
    }

    @ViewBuilder
    private var configContent: some View {
        if appState.configLayout(for: item.id) == .grid {
            configGrid
        } else {
            configList
        }
    }

    private var configGrid: some View {
        ScrollView {
            VStack(spacing: 0) {
                infoBanner

                HStack(alignment: .top, spacing: SessionTheme.Spacing.lg) {
                    ForEach(0 ..< 2, id: \.self) { column in
                        LazyVStack(spacing: SessionTheme.Spacing.lg) {
                            ForEach(modelsForColumn(column), id: \.element) { index, model in
                                ModelCard(
                                    name: model,
                                    filterQuery: filterQuery,
                                    isDefault: model == (currentDefault ?? provider.defaultModelName),
                                    isProjectDefault: model == projectModel,
                                    hasProject: appState.configProjectPath != nil,
                                    onSetDefault: { setDefault(model) },
                                    onSetProjectDefault: { setProjectDefault(model) },
                                    onClearProjectDefault: { clearProjectDefault() }
                                )
                                .shimmerReveal(
                                    isRevealed: isRevealed,
                                    delay: Double(min(index, 7)) * 0.04,
                                    cornerRadius: SessionTheme.Radius.md
                                )
                            }
                        }
                    }
                }
                .padding(.horizontal, SessionTheme.Spacing.xxxl)
                .padding(.top, SessionTheme.Spacing.lg)
                .padding(.bottom, SessionTheme.Spacing.xxl)
            }
        }
        .scrollIndicators(.never)
    }

    private func modelsForColumn(_ column: Int) -> [(offset: Int, element: String)] {
        Array(filteredModels.enumerated()).filter { $0.offset % 2 == column }
    }

    private var configList: some View {
        ScrollView {
            VStack(spacing: 0) {
                infoBanner

                LazyVStack(spacing: SessionTheme.Spacing.md) {
                    ForEach(Array(filteredModels.enumerated()), id: \.element) { index, model in
                        ModelCard(
                            name: model,
                            filterQuery: filterQuery,
                            isDefault: model == (currentDefault ?? provider.defaultModelName),
                            isProjectDefault: model == projectModel,
                            hasProject: appState.configProjectPath != nil,
                            onSetDefault: { setDefault(model) },
                            onSetProjectDefault: { setProjectDefault(model) },
                            onClearProjectDefault: { clearProjectDefault() }
                        )
                        .shimmerReveal(
                            isRevealed: isRevealed,
                            delay: Double(min(index, 9)) * 0.03,
                            cornerRadius: SessionTheme.Radius.md
                        )
                    }
                }
                .padding(.horizontal, SessionTheme.Spacing.xxxl)
                .padding(.top, SessionTheme.Spacing.lg)
                .padding(.bottom, SessionTheme.Spacing.xxl)
            }
        }
        .scrollIndicators(.never)
    }

    private var infoBanner: some View {
        HStack(spacing: SessionTheme.Spacing.sm) {
            Image(systemName: "info.circle")
                .font(SessionTheme.Typography.caption)
                .foregroundStyle(SessionTheme.Colors.blue)

            Text(
                appState.providerKind == .cursor
                    ? "Model preference is read from ~/.cursor/cli-config.json. Change it in Cursor settings or via the Cursor CLI."
                    : "The default model can also be set via the `ANTHROPIC_MODEL` environment variable, which takes precedence over ~/.claude/settings.json."
            )
            .font(SessionTheme.Typography.caption)
            .foregroundStyle(SessionTheme.Colors.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(SessionTheme.Spacing.lg)
        .background(
            RoundedRectangle(cornerRadius: SessionTheme.Radius.md)
                .fill(SessionTheme.Colors.blue.opacity(0.05))
                .overlay(
                    RoundedRectangle(cornerRadius: SessionTheme.Radius.md)
                        .strokeBorder(SessionTheme.Colors.blue.opacity(0.1))
                )
        )
        .padding(.horizontal, SessionTheme.Spacing.xxxl)
        .padding(.top, SessionTheme.Spacing.lg)
        .padding(.bottom, SessionTheme.Spacing.sm)
    }

    private func loadProjectModel() {
        switch appState.providerKind {
        case .cursor:
            projectModel = CursorConfigLoader.selectedModelDisplayName()
        case .claudeCode:
            guard let path = appState.configProjectPath else {
                projectModel = nil
                return
            }
            projectModel = ClaudeConfigLoader.loadProjectModel(projectPath: path)
        }
    }

    private func setDefault(_ model: String) {
        Task.detached {
            SettingsWriter.setDefaultModel(model)
            await MainActor.run {
                withAnimation(.easeInOut(duration: 0.2)) {
                    currentDefault = model
                }
                appState.showToast("Set **\(model)** as default model", icon: "star.fill")
            }
        }
    }

    private func setProjectDefault(_ model: String) {
        guard let path = appState.configProjectPath else { return }
        Task.detached {
            SettingsWriter.setProjectModel(model, projectPath: path)
            await MainActor.run {
                withAnimation(.easeInOut(duration: 0.2)) {
                    projectModel = model
                }
                appState.showToast(
                    "Set **\(model)** as project default",
                    icon: "folder.fill"
                )
            }
        }
    }

    private func clearProjectDefault() {
        guard let path = appState.configProjectPath else { return }
        Task.detached {
            SettingsWriter.setProjectModel(nil, projectPath: path)
            await MainActor.run {
                withAnimation(.easeInOut(duration: 0.2)) {
                    projectModel = nil
                }
                appState.showToast("Cleared project model override", icon: "folder.badge.minus")
            }
        }
    }
}

// MARK: - Model Card

private struct ModelCard: View {
    let name: String
    var filterQuery: String = ""
    let isDefault: Bool
    let isProjectDefault: Bool
    let hasProject: Bool
    let onSetDefault: () -> Void
    let onSetProjectDefault: () -> Void
    let onClearProjectDefault: () -> Void
    @State
    private var isHovered = false

    private var modelDescription: String {
        switch name {
        case "Opus 4":
            "Most capable model for complex reasoning, analysis, and multi-step tasks"
        case "Sonnet 4":
            "Balanced performance for everyday coding and conversation"
        case "Haiku 3.5":
            "Fastest model for quick responses and lightweight tasks"
        default:
            ""
        }
    }

    private var modelStrengths: [String] {
        switch name {
        case "Opus 4":
            ["Complex multi-step reasoning", "Large codebase analysis", "Architecture design", "Nuanced debugging"]
        case "Sonnet 4":
            ["Fast interactive coding", "Code generation", "Refactoring", "Everyday tasks"]
        case "Haiku 3.5":
            ["Fastest response time", "Simple lookups", "Quick edits", "Low-latency workflows"]
        default:
            []
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: SessionTheme.Spacing.sm) {
            HStack(spacing: SessionTheme.Spacing.sm) {
                Text(HighlightedText.fuzzyAttributedString(name, query: filterQuery))
                    .font(SessionTheme.Typography.bodyMedium)
                    .foregroundStyle(SessionTheme.Colors.textPrimary)

                if isDefault {
                    HStack(spacing: SessionTheme.Spacing.xs) {
                        Image(systemName: "star.fill")
                            .font(SessionTheme.Typography.nano)
                        Text("Global Default")
                            .font(SessionTheme.Typography.tiny)
                    }
                    .foregroundStyle(SessionTheme.Colors.accent)
                    .padding(.horizontal, SessionTheme.Spacing.sm)
                    .padding(.vertical, 3)
                    .background(Capsule().fill(SessionTheme.Colors.accentDim))
                }

                if isProjectDefault {
                    HStack(spacing: SessionTheme.Spacing.xs) {
                        Image(systemName: "folder.fill")
                            .font(SessionTheme.Typography.nano)
                        Text("Project Default")
                            .font(SessionTheme.Typography.tiny)
                    }
                    .foregroundStyle(SessionTheme.Colors.green)
                    .padding(.horizontal, SessionTheme.Spacing.sm)
                    .padding(.vertical, 3)
                    .background(Capsule().fill(SessionTheme.Colors.green.opacity(0.12)))
                }

                Spacer()
            }

            if !modelDescription.isEmpty {
                Text(modelDescription)
                    .font(SessionTheme.Typography.caption)
                    .foregroundStyle(SessionTheme.Colors.textSecondary)
                    .multilineTextAlignment(.leading)
            }

            if !modelStrengths.isEmpty {
                VStack(alignment: .leading, spacing: SessionTheme.Spacing.xs) {
                    ForEach(modelStrengths, id: \.self) { strength in
                        HStack(spacing: SessionTheme.Spacing.sm) {
                            Image(systemName: "checkmark.circle.fill")
                                .font(SessionTheme.Typography.micro)
                                .foregroundStyle(SessionTheme.Colors.green)
                            Text(strength)
                                .font(SessionTheme.Typography.tiny)
                                .foregroundStyle(SessionTheme.Colors.textTertiary)
                        }
                    }
                }
                .padding(.top, SessionTheme.Spacing.xs)
            }

            if !isDefault || (hasProject && !isProjectDefault) || isProjectDefault {
                Divider().opacity(0.2)

                HStack(spacing: SessionTheme.Spacing.md) {
                    if !isDefault {
                        Button {
                            onSetDefault()
                        } label: {
                            HStack(spacing: SessionTheme.Spacing.xs) {
                                Image(systemName: "star")
                                    .font(SessionTheme.Typography.micro)
                                Text("Set as Default")
                                    .font(SessionTheme.Typography.tiny)
                            }
                            .foregroundStyle(SessionTheme.Colors.accent)
                        }
                        .buttonStyle(.plain)
                    }

                    if hasProject, !isProjectDefault {
                        Button {
                            onSetProjectDefault()
                        } label: {
                            HStack(spacing: SessionTheme.Spacing.xs) {
                                Image(systemName: "folder.badge.plus")
                                    .font(SessionTheme.Typography.micro)
                                Text("Set as Project Default")
                                    .font(SessionTheme.Typography.tiny)
                            }
                            .foregroundStyle(SessionTheme.Colors.green)
                        }
                        .buttonStyle(.plain)
                    }

                    if isProjectDefault {
                        Button {
                            onClearProjectDefault()
                        } label: {
                            HStack(spacing: SessionTheme.Spacing.xs) {
                                Image(systemName: "folder.badge.minus")
                                    .font(SessionTheme.Typography.micro)
                                Text("Clear Project Override")
                                    .font(SessionTheme.Typography.tiny)
                            }
                            .foregroundStyle(SessionTheme.Colors.red)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(SessionTheme.Spacing.lg)
        .cardChrome(isHovered: isHovered)
        .onHover { isHovered = $0 }
    }
}
