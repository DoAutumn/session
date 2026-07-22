import SwiftUI

extension View {
    func cardChrome(isHovered: Bool, isSelected: Bool = false) -> some View {
        background(
            RoundedRectangle(cornerRadius: SessionTheme.Radius.md)
                .fill(isHovered ? SessionTheme.Colors.bgCardHover : SessionTheme.Colors.bgCard)
        )
        .overlay(
            RoundedRectangle(cornerRadius: SessionTheme.Radius.md)
                .strokeBorder(
                    isSelected
                        ? SessionTheme.Colors.accent
                        : isHovered
                        ? SessionTheme.Colors.borderEmphasis
                        : SessionTheme.Colors.border,
                    lineWidth: 1
                )
        )
    }
}
