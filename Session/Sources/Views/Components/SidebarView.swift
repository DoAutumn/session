import SwiftUI

struct SidebarView: View {
    @Environment(AppState.self)
    private var appState
    @Environment(\.provider)
    private var provider
    @AppStorage("accentColor")
    private var accentColorRaw = AccentColor.golden.rawValue
    @AppStorage("colorTheme")
    private var colorThemeRaw = ColorTheme.default.rawValue
    var body: some View {
        VStack(spacing: 0) {
            providerPicker
            navigationItems
            Spacer()
        }
        .background {
            Color.clear
        }
    }

    // MARK: - Provider Switch

    private var providerPicker: some View {
        Picker("", selection: Binding(
            get: { appState.providerKind },
            set: { appState.providerKind = $0 }
        )) {
            ForEach(ProviderKind.allCases) { kind in
                Text(kind.displayName).tag(kind)
            }
        }
        .pickerStyle(.segmented)
        .labelsHidden()
        .padding(.horizontal, SessionTheme.Spacing.md)
        .padding(.top, SessionTheme.Spacing.md)
        .padding(.bottom, SessionTheme.Spacing.sm)
        .help("Switch between Claude Code and Cursor data sources")
    }

    // MARK: - Navigation

    private var mainNavItems: [NavigationItem] {
        provider.navigationItems.filter { $0.section == .main }
    }

    private var configNavItems: [NavigationItem] {
        provider.navigationItems.filter { $0.section == .config }
    }

    private var allNavItems: [NavigationItem] {
        mainNavItems + configNavItems
    }

    private var navigationItems: some View {
        VStack(spacing: SessionTheme.Spacing.xxs) {
            ForEach(Array(allNavItems.enumerated()), id: \.element.id) { index, item in
                navItemButton(for: item, index: index)
            }
        }
        .padding(.horizontal, SessionTheme.Spacing.md)
        .padding(.bottom, SessionTheme.Spacing.md)
        .task(id: appState.providerKind) {
            await recomputeSidebarCounts()
        }
        .onChange(of: appState.configProjectPath) {
            Task { await recomputeSidebarCounts() }
        }
    }

    private func navItemButton(for item: NavigationItem, index: Int) -> some View {
        @Bindable
        var state = appState
        let isKeyboardSelected = appState.sidebarKeyboardIndex == index
        return Button {
            state.selectedNav = item
        } label: {
            HStack(alignment: .firstTextBaseline) {
                Label(item.title, systemImage: item.systemImage)

                Spacer()

                if let count = appState.sidebarCounts[item.id] {
                    Text("\(count)")
                        .font(SessionTheme.Typography.tiny)
                        .foregroundStyle(SessionTheme.Colors.textTertiary)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 1)
                        .background(
                            Capsule().fill(SessionTheme.Colors.bgCard)
                        )
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(NavItemButtonStyle(
            isActive: appState.selectedNav == item,
            isKeyboardSelected: isKeyboardSelected
        ))
    }

    private func recomputeSidebarCounts() async {
        let modelsCount = provider.supportedModels.count
        let projectPath = appState.effectiveConfigProjectPath
        let kind = appState.providerKind
        let counts = await Task.detached {
            AppState.computeSidebarCounts(
                providerKind: kind,
                supportedModelsCount: modelsCount,
                projectPath: projectPath
            )
        }.value
        appState.sidebarCounts = counts
    }
}

// MARK: - Button Styles

private struct NavItemButtonStyle: ButtonStyle {
    let isActive: Bool
    var isKeyboardSelected: Bool = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(SessionTheme.Typography.body)
            .foregroundStyle(isActive ? SessionTheme.Colors.accent : SessionTheme.Colors.textSecondary)
            .padding(.horizontal, SessionTheme.Spacing.sm)
            .padding(.vertical, SessionTheme.Spacing.xs)
            .background(
                RoundedRectangle(cornerRadius: SessionTheme.Radius.sm, style: .continuous)
                    .fill(isActive ? SessionTheme.Colors.accent.opacity(0.12) : Color.clear)
            )
            .overlay {
                if isKeyboardSelected, !isActive {
                    RoundedRectangle(cornerRadius: SessionTheme.Radius.sm, style: .continuous)
                        .strokeBorder(SessionTheme.Colors.accent.opacity(0.4), lineWidth: 1)
                }
            }
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}
