import SwiftUI

struct ConfigProjectPicker: View {
    @Environment(AppState.self)
    private var appState

    var body: some View {
        HStack(spacing: SessionTheme.Spacing.sm) {
            Image(systemName: "folder.fill")
                .font(SessionTheme.Typography.caption)
                .foregroundStyle(
                    appState.configProjectPath != nil
                        ? SessionTheme.Colors.green
                        : SessionTheme.Colors.textTertiary
                )

            if let name = appState.configProjectName {
                Text(name)
                    .font(SessionTheme.Typography.caption)
                    .foregroundStyle(SessionTheme.Colors.textPrimary)
                    .lineLimit(1)

                Button {
                    appState.configProjectPath = nil
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(SessionTheme.Typography.caption)
                        .foregroundStyle(SessionTheme.Colors.textTertiary)
                }
                .buttonStyle(.plain)
            } else {
                Text("No project selected")
                    .font(SessionTheme.Typography.caption)
                    .foregroundStyle(SessionTheme.Colors.textTertiary)
            }

            Spacer()

            Button {
                browseForProject()
            } label: {
                Text("Browse\u{2026}")
                    .font(SessionTheme.Typography.caption)
                    .foregroundStyle(SessionTheme.Colors.textSecondary)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, SessionTheme.Spacing.md)
        .padding(.vertical, SessionTheme.Spacing.sm)
    }

    private func browseForProject() {
        let panel = NSOpenPanel()
        panel.title = "Select Project Folder"
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false

        if panel.runModal() == .OK, let url = panel.url {
            let path = url.path
            appState.configProjectPath = path

            let claudeDir = url.appendingPathComponent(".claude")
            var isDir: ObjCBool = false
            if !FileManager.default.fileExists(atPath: claudeDir.path, isDirectory: &isDir) || !isDir.boolValue {
                appState.showToast(
                    "No .claude/ directory found in **\(url.lastPathComponent)**",
                    icon: "exclamationmark.triangle.fill",
                    style: .info
                )
            }
        }
    }
}
