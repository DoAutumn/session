import SwiftUI

enum AnalyticsColorPalette {
    static let all: [Color] = [
        SessionTheme.Colors.accent,
        SessionTheme.Colors.blue,
        SessionTheme.Colors.purple,
        SessionTheme.Colors.teal,
        SessionTheme.Colors.green,
        SessionTheme.Colors.orange,
    ]

    static func colors(count: Int) -> [Color] {
        Array(all.prefix(count))
    }
}
