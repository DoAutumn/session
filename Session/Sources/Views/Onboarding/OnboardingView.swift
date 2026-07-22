import SwiftUI

struct OnboardingView: View {
    @Environment(\.dismiss)
    private var dismiss
    @State
    private var currentPage = 0
    @State
    private var cliDetected = false
    @State
    private var sessionsExist = false

    private let totalPages = 3

    var body: some View {
        VStack(spacing: 0) {
            Group {
                switch currentPage {
                case 0: welcomePage
                case 1: cliCheckPage
                default: featuresPage
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .animation(.easeInOut(duration: 0.35), value: currentPage)

            bottomBar
        }
        .frame(width: 520, height: 480)
        .background(SessionTheme.Colors.bgApp)
        .task {
            cliDetected = detectCLI()
            sessionsExist = checkSessionsExist()
        }
    }

    // MARK: - Pages

    private var welcomePage: some View {
        VStack(spacing: SessionTheme.Spacing.xxl) {
            Spacer()

            Image(nsImage: NSApp.applicationIconImage)
                .resizable()
                .frame(width: SessionTheme.IconSize.xl, height: SessionTheme.IconSize.xl)
                .clipShape(RoundedRectangle(cornerRadius: SessionTheme.Radius.xl))

            VStack(spacing: SessionTheme.Spacing.md) {
                Text("Welcome to Session")
                    .font(SessionTheme.Typography.heroTitle)
                    .foregroundStyle(SessionTheme.Colors.textPrimary)

                Text(
                    // swiftlint:disable:next line_length
                    "A native macOS companion for Claude Code.\nBrowse sessions, explore configurations, and search across your entire Claude Code history."
                )
                .font(SessionTheme.Typography.body)
                .foregroundStyle(SessionTheme.Colors.textSecondary)
                .multilineTextAlignment(.center)
                .lineSpacing(SessionTheme.Spacing.xxs)
                .frame(maxWidth: 380)
            }

            Spacer()
            Spacer()
        }
        .padding(.horizontal, SessionTheme.Spacing.xxxl)
        .transition(.asymmetric(
            insertion: .move(edge: .trailing).combined(with: .opacity),
            removal: .move(edge: .leading).combined(with: .opacity)
        ))
    }

    private var cliCheckPage: some View {
        VStack(spacing: SessionTheme.Spacing.xxl) {
            Spacer()

            Image(systemName: cliDetected ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                .font(.system(size: SessionTheme.IconSize.lg))
                .foregroundStyle(cliDetected ? SessionTheme.Colors.green : SessionTheme.Colors.accent)
                .contentTransition(.symbolEffect(.replace))

            VStack(spacing: SessionTheme.Spacing.md) {
                Text(cliDetected ? "Claude Code Detected" : "Claude Code Not Found")
                    .font(SessionTheme.Typography.heading)
                    .foregroundStyle(SessionTheme.Colors.textPrimary)

                if cliDetected {
                    VStack(spacing: SessionTheme.Spacing.sm) {
                        statusRow(
                            "CLI installed",
                            icon: "checkmark.circle.fill",
                            color: SessionTheme.Colors.green
                        )
                        statusRow(
                            sessionsExist ? "Sessions found" : "No sessions yet — use Claude Code to create your first",
                            icon: sessionsExist ? "checkmark.circle.fill" : "circle.dashed",
                            color: sessionsExist ? SessionTheme.Colors.green : SessionTheme.Colors.textTertiary
                        )
                    }
                } else {
                    Text("Install Claude Code to get started:")
                        .font(SessionTheme.Typography.caption)
                        .foregroundStyle(SessionTheme.Colors.textSecondary)

                    Text("npm install -g @anthropic-ai/claude-code")
                        .font(SessionTheme.Typography.code)
                        .foregroundStyle(SessionTheme.Colors.textPrimary)
                        .padding(.horizontal, SessionTheme.Spacing.lg)
                        .padding(.vertical, SessionTheme.Spacing.sm)
                        .background(
                            RoundedRectangle(cornerRadius: SessionTheme.Radius.sm)
                                .fill(SessionTheme.Colors.bgElevated)
                        )
                }
            }

            Spacer()
            Spacer()
        }
        .padding(.horizontal, SessionTheme.Spacing.xxxl)
        .transition(.asymmetric(
            insertion: .move(edge: .trailing).combined(with: .opacity),
            removal: .move(edge: .leading).combined(with: .opacity)
        ))
    }

    private var featuresPage: some View {
        VStack(spacing: SessionTheme.Spacing.xxl) {
            Spacer()

            Text("Key Features")
                .font(SessionTheme.Typography.heading)
                .foregroundStyle(SessionTheme.Colors.textPrimary)

            VStack(alignment: .leading, spacing: SessionTheme.Spacing.lg) {
                featureHighlight(
                    icon: "list.bullet.rectangle.fill",
                    title: "Session Browser",
                    description: "Browse conversations grouped by project",
                    color: SessionTheme.Colors.blue
                )
                featureHighlight(
                    icon: "magnifyingglass",
                    title: "Universal Search",
                    description: "Search everything with \u{2318}K",
                    color: SessionTheme.Colors.accent
                )
                featureHighlight(
                    icon: "gearshape.2.fill",
                    title: "Configuration Manager",
                    description: "Manage commands, skills, MCP servers, and more",
                    color: SessionTheme.Colors.green
                )
                featureHighlight(
                    icon: "arrow.trianglehead.2.clockwise",
                    title: "Live Reload",
                    description: "Auto-updates as you use Claude Code",
                    color: SessionTheme.Colors.purple
                )
            }
            .frame(maxWidth: 360)

            Spacer()
            Spacer()
        }
        .padding(.horizontal, SessionTheme.Spacing.xxxl)
        .transition(.asymmetric(
            insertion: .move(edge: .trailing).combined(with: .opacity),
            removal: .move(edge: .leading).combined(with: .opacity)
        ))
    }

    // MARK: - Bottom Bar

    private var bottomBar: some View {
        ZStack {
            // Page indicators — centered
            HStack(spacing: SessionTheme.Spacing.sm) {
                ForEach(0 ..< totalPages, id: \.self) { page in
                    Capsule()
                        .fill(
                            page == currentPage
                                ? SessionTheme.Colors.accent
                                : SessionTheme.Colors.textTertiary.opacity(0.25)
                        )
                        .frame(
                            width: page == currentPage ? SessionTheme.Spacing.xl : SessionTheme.Spacing.sm,
                            height: SessionTheme.Spacing.sm
                        )
                        .animation(.easeInOut(duration: 0.25), value: currentPage)
                }
            }

            // Back + Continue — edges
            HStack {
                Button {
                    withAnimation { currentPage -= 1 }
                } label: {
                    Image(systemName: "chevron.left")
                        .font(SessionTheme.Typography.caption)
                        .foregroundStyle(SessionTheme.Colors.textSecondary)
                }
                .buttonStyle(.plain)
                .opacity(currentPage > 0 ? 1 : 0)
                .disabled(currentPage == 0)

                Spacer()

                if currentPage < totalPages - 1 {
                    Button("Continue") {
                        withAnimation { currentPage += 1 }
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(SessionTheme.Colors.accent)
                    .controlSize(.large)
                } else {
                    Button("Get Started") {
                        dismiss()
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(SessionTheme.Colors.accent)
                    .controlSize(.large)
                }
            }
        }
        .padding(.horizontal, SessionTheme.Spacing.xxl)
        .padding(.vertical, SessionTheme.Spacing.lg)
        .background(SessionTheme.Colors.bgCard.opacity(0.5))
        .onKeyPress(.leftArrow) {
            guard currentPage > 0 else { return .ignored }
            withAnimation { currentPage -= 1 }
            return .handled
        }
        .onKeyPress(.rightArrow) {
            guard currentPage < totalPages - 1 else { return .ignored }
            withAnimation { currentPage += 1 }
            return .handled
        }
    }

    // MARK: - Helpers

    private func statusRow(_ text: String, icon: String, color: Color) -> some View {
        HStack(spacing: SessionTheme.Spacing.sm) {
            Image(systemName: icon)
                .font(SessionTheme.Typography.caption)
                .foregroundStyle(color)
            Text(text)
                .font(SessionTheme.Typography.caption)
                .foregroundStyle(SessionTheme.Colors.textSecondary)
        }
    }

    private func featureHighlight(icon: String, title: String, description: String, color: Color) -> some View {
        HStack(spacing: SessionTheme.Spacing.md) {
            Image(systemName: icon)
                .font(.system(size: SessionTheme.IconSize.sm))
                .foregroundStyle(color)
                .symbolRenderingMode(.hierarchical)
                .frame(width: SessionTheme.IconSize.md, height: SessionTheme.IconSize.md)
                .background(
                    RoundedRectangle(cornerRadius: SessionTheme.Radius.sm)
                        .fill(color.opacity(0.1))
                )

            VStack(alignment: .leading, spacing: SessionTheme.Spacing.xxs) {
                Text(title)
                    .font(SessionTheme.Typography.captionMedium)
                    .foregroundStyle(SessionTheme.Colors.textPrimary)
                Text(description)
                    .font(SessionTheme.Typography.tiny)
                    .foregroundStyle(SessionTheme.Colors.textTertiary)
            }
        }
    }

    nonisolated private func detectCLI() -> Bool {
        let paths = [
            "/usr/local/bin/claude",
            "/opt/homebrew/bin/claude",
            "\(NSHomeDirectory())/.npm/bin/claude",
            "\(NSHomeDirectory())/.local/bin/claude",
        ]
        return paths.contains { FileManager.default.fileExists(atPath: $0) }
    }

    nonisolated private func checkSessionsExist() -> Bool {
        let projectsDir = "\(NSHomeDirectory())/.claude/projects"
        guard let contents = try? FileManager.default.contentsOfDirectory(atPath: projectsDir) else {
            return false
        }
        return !contents.isEmpty
    }
}
